#!/bin/sh
# catch-up.sh — list steps that should have started and did not (ADR-027).
#
# Usage: catch-up.sh respond|plan|gate-sync|implement|retro [--brain OWNER/REPO] [--project OWNER/REPO]
#   respond, plan, gate-sync run from the brain checkout; implement, retro from the project's.
#   This checkout's repo and the owner come from its .segoy/config.yml. For plan and gate-sync
#   the project is the one checkout beside the brain with a project_repo, or --project.
# Reads GitHub only (gh api, jq); never writes.
#
# Prints one of:
#   paused: REPO                          an open segoy:paused issue; stop
#   nothing: REASON                       no work; stop
#   todo WHAT ID URL since TIME           one line per item to do now, in order
#   waiting N                             after the todo lines: N more items for later runs
#     WHAT: revise-spec|reply|triage (respond), plan, gate-sync, build|revise (implement), retro
#     ID is the idea ID, or - when there is none; TIME is the event that was missed.
# Exit status: 0 for all of the above, 2 on any error. An error is never "nothing to do".
#
# A step counts as missed when its merge, close or capture is 2 hours to 14 days old, and it
# left no trace: no result PR in any state and no failed or stopped run comment. After a closed
# result or a failed run, only the owner restarts it: a comment whose first line is "retry" on
# the PR that starts the step, or the answer "replan" in the brain.
# gate-sync also lists merged segoy:retro PRs with a `report` block (an external builder's,
# protocol 3.11), broken ones too. A retro without one is from Segoy's own builder.

set -u

MIN_AGE=7200      # 2 hours: an event run may still be working
MAX_AGE=1209600   # 14 days: older work is the weekly review's to report
MAX_PAGES=50

die() { echo "catch-up.sh: error: $*. This does not mean there is nothing to do." >&2; exit 2; }
usage() { echo "usage: catch-up.sh respond|plan|gate-sync|implement|retro [--brain OWNER/REPO] [--project OWNER/REPO]" >&2; exit 2; }

mode=${1:-}
case $mode in respond|plan|gate-sync|implement|retro) shift ;; *) usage ;; esac
brain='' project=''
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage
  case $1 in --brain) brain=$2 ;; --project) project=$2 ;; *) usage ;; esac
  shift 2
done
for c in gh jq; do command -v "$c" > /dev/null 2>&1 || die "$c is required"; done

root=$(cd "$(dirname "$0")/../.." && pwd) || die "cannot find the checkout"
conf=$root/.segoy/config.yml
[ -r "$conf" ] || die "cannot read $conf"

# cfg FILE KEY — a top-level value, without comment and quotes.
cfg() {
  tr -d '\r' < "$1" | sed -n "s/^$2:[[:space:]]*//p" | head -n 1 |
    sed -e 's/[[:space:]]*#.*$//' -e 's/[[:space:]]*$//' -e "s/^[\"']//" -e "s/[\"']\$//"
}
repo_ok() {
  case $1 in ''|*[!A-Za-z0-9._/-]*|*/*/*|/*|*/) return 1 ;; */*) return 0 ;; *) return 1 ;; esac
}

owner=$(cfg "$conf" owner)
case $owner in ''|*[!A-Za-z0-9-]*) die "no owner in $conf" ;; esac
label=$(cfg "$conf" answer_label); label=${label:-answered}

case $mode in
  respond|plan|gate-sync)
    [ -n "$brain" ] || brain=$(cfg "$conf" brain_repo)
    repo_ok "$brain" || die "no brain_repo in $conf; pass --brain OWNER/REPO" ;;
esac
case $mode in
  implement|retro)
    [ -n "$project" ] || project=$(cfg "$conf" project_repo) ;;
  plan|gate-sync)
    if [ -z "$project" ]; then
      for f in "$root"/../*/.segoy/config.yml; do
        [ -r "$f" ] || continue
        p=$(cfg "$f" project_repo)
        [ -n "$p" ] || continue
        [ -z "$project" ] || die "more than one project checkout beside the brain; pass --project OWNER/REPO"
        project=$p
      done
    fi ;;
esac
[ "$mode" = respond ] || repo_ok "$project" || die "cannot tell which project this is; pass --project OWNER/REPO"

case $mode in implement|retro)
  builder=$(cfg "$conf" builder)
  case $builder in
    ''|segoy) ;;
    external) echo "nothing: builder is external"; exit 0 ;;
    *) die "unknown builder in $conf: $builder" ;;
  esac ;;
esac

T=$(mktemp -d) || die "cannot make a temporary folder"
trap 'rm -rf "$T"' EXIT
now=$(jq -nr --arg t "${SEGOY_NOW:-}" 'if $t == "" then now | floor else $t | fromdateiso8601 end') || die "bad SEGOY_NOW"

# call ENDPOINT — one GET into $T/page, tried twice. 1 = not found (404); any other failure ends the run.
call() {
  for try in 1 2; do
    gh api "$1" > "$T/page" 2> "$T/err" && return 0
    grep -q 'HTTP 404' "$T/err" && return 1
    [ "$try" -eq 2 ] || sleep "${SEGOY_RETRY_WAIT:-3}"
  done
  die "gh api $1 failed: $(head -n 1 "$T/err")"
}

# fetch FILE ENDPOINT — every page of a list as one JSON array in FILE. Pages are counted here,
# because gh's own --paginate can stop after the first one behind a proxy.
fetch() {
  case $2 in *\?*) sep='&' ;; *) sep='?' ;; esac
  page=1; echo '[]' > "$1"
  while :; do
    call "$2${sep}per_page=100&page=$page" || die "gh api $2: not found, or no access"
    got=$(jq -r 'if type == "array" then length else "bad" end' "$T/page" 2> /dev/null)
    case $got in ''|*[!0-9]*) die "gh api $2: unexpected answer" ;; esac
    jq -s 'add' "$1" "$T/page" > "$T/sum" || die "cannot read the answer of gh api $2"
    mv "$T/sum" "$1"
    [ "$got" -eq 100 ] || return 0
    page=$((page + 1))
    [ "$page" -le "$MAX_PAGES" ] || die "gh api $2: more than $MAX_PAGES pages"
  done
}

# Shared jq definitions. The only trusted authors are the owner and bots: in a public project
# anyone can comment. Agent comments carry a `run` block, the owner's never do (protocol §3.4).
# shellcheck disable=SC2016  # $x and \(...) are jq syntax, not shell.
LIB='
def age: $now - fromdateiso8601;
def due: age >= $min and age <= $max;
def recent: age <= $max;
def blocks: ("\n" + (. // "") | gsub("\r"; "")) | split("\n```segoy\n")[1:]
  | map(split("\n```")[0] | fromjson? | objects);
def runs: (.body | blocks) | map(select(.kind == "run"));
def by_owner: (.user.login // "" | ascii_downcase) == ($owner | ascii_downcase);
def trusted: by_owner or .user.type == "Bot";
def agent: trusted and (runs | length > 0);
def said: by_owner and (runs | length == 0);
def idea: [.title | capture("\\((?<id>I-[0-9]{8}-[0-9]+)\\)\\s*$").id][0];
def has_label(l): any(.labels[]?; .name == l);
def merged: .pull_request.merged_at;
# reports: the text of each `report` block, readable or not. Examples in a four-backtick fence do not count.
def reports: ("\n" + (.body // "") | gsub("\r"; "") | gsub("\n````[^\n]*\n[\\s\\S]*?\n````[^\n]*"; "")) | split("\n```segoy\n")[1:]
  | map(split("\n```")[0] | select((fromjson? // null) as $b | if ($b | type) == "object" then $b.kind == "report"
    else test("\\bkind\"?\\s*:\\s*\"?report\\b") end));
def final_report: idea as $id | reports | length == 1
  and (.[0] | (fromjson? // null) | type == "object" and .final == true and .idea == $id);
def failed(skills): [.[] | select(agent) | select(any(runs[]; (.skill // "" | tostring | ltrimstr("segoy-")) as $s
  | (skills | index($s)) and (.outcome == "failed" or .outcome == "stopped"))) | .created_at] | max;
def retried: [.[] | select(said and (.body // "" | test("^\\s*/?retry\\s*[.!]?\\s*(\\n|$)"; "i"))) | .created_at] | max;
def replanned: [.[] | select(agent and any(.body | blocks[]; .kind == "decision" and .gate == "plan" and .outcome == "changed")) | .created_at] | max;
# unanswered(start): time of the newest owner words, if nothing by an agent came after them.
def unanswered(start): ([.[] | select(agent) | .created_at] | max // start) as $a
  | [.[] | select(said) | .created_at] | max | select(. != null and . > $a);
# verdict(start; block; go): when the step was missed, or nothing. block = its last closed result
# or failure, go = the last time the owner asked for another try. null sorts before any time.
def verdict(start; block; go): if go != null and go > start and go > block then go | select(recent)
  elif block != null then empty else start | select(due) end;
'
# q OUT PROGRAM [jq options and files]
q() {
  out=$1 prog=$2; shift 2
  jq -r --argjson now "$now" --argjson min "$MIN_AGE" --argjson max "$MAX_AGE" --arg owner "$owner" \
     --arg answered "$label" "$LIB$prog" "$@" > "$out" || die "cannot evaluate GitHub's answer"
}

# paused REPO — print and end the run if automation is paused there.
paused() {
  fetch "$T/paused" "repos/$1/issues?state=open&labels=segoy:paused"
  [ "$(jq length "$T/paused")" -eq 0 ] || { echo "paused: $1"; exit 0; }
}

# finish MAX REASON — print the oldest MAX lines of $T/todo ("TIME WHAT ID URL"), or REASON.
finish() {
  if [ ! -s "$T/todo" ]; then echo "nothing: $1"; exit 0; fi
  sort "$T/todo" | awk -v max="$2" 'NR <= max { print "todo", $2, $3, $4, "since", $1 } END { if (NR > max) print "waiting", NR - max }'
  exit 0
}
: > "$T/todo"

# talk FILE REPO NUMBER — a PR's comments, reviews and line comments in one array.
talk() {
  fetch "$1" "repos/$2/issues/$3/comments"
  fetch "$T/reviews" "repos/$2/pulls/$3/reviews"
  fetch "$T/lines" "repos/$2/pulls/$3/comments"
  jq -s '.[0] + (.[1] | map(select((.body // "") != "" and .submitted_at) | .created_at = .submitted_at)) + .[2]' \
    "$1" "$T/reviews" "$T/lines" > "$T/sum" || die "cannot read the comments of $2#$3"
  mv "$T/sum" "$1"
}

# idea_issues REPO STATE... — for each open brain issue in one of the states: its comments in
# $T/issue-<n>, and a line "ID STATE NUMBER" in $T/ideas.
idea_issues() {
  repo=$1; shift; : > "$T/ideas"
  for st in "$@"; do
    fetch "$T/issues" "repos/$repo/issues?state=open&labels=state:$st"
    q "$T/numbers" '.[] | select(.pull_request | not) | select(.comments > 0) | .number' "$T/issues"
    while read -r n <&3; do
      fetch "$T/issue-$n" "repos/$repo/issues/$n/comments"
      # shellcheck disable=SC2016
      q "$T/ids" '[.[] | select(agent) | runs[] | .idea | strings] | unique[] | "\(.) \($st) \($n)"' \
        --arg st "$st" --arg n "$n" "$T/issue-$n"
      cat "$T/ids" >> "$T/ideas"
    done 3< "$T/numbers"
  done
}

# candidates — merged source PRs ($T/src) without an open or merged result PR ($T/res), newest
# per idea: "NUMBER ID URL MERGED LAST-CLOSED-RESULT|-".
# shellcheck disable=SC2016
CANDIDATES='$res[0] as $r | [.[] | select(merged) | .idea = idea | select(.idea)] | group_by(.idea)[] | max_by(merged)
  | .idea as $id | [$r[] | select(idea == $id)] as $mine
  | select(all($mine[]; .state == "closed" and (merged | not)))
  | ([$mine[].closed_at] | max) as $closed
  | select((merged | recent) or (.updated_at | recent) or ($replan and $closed))
  | "\(.number) \(.idea) \(.html_url) \(merged) \($closed // "-")"'

case $mode in
respond)
  # One listing of open issues and PRs answers the pause check and all three searches.
  fetch "$T/open" "repos/$brain/issues?state=open"
  q "$T/n" '[.[] | select(has_label("segoy:paused"))] | length' "$T/open"
  [ "$(cat "$T/n")" -eq 0 ] || { echo "paused: $brain"; exit 0; }
  # shellcheck disable=SC2016
  q "$T/list" '.[] | (if .pull_request then select(has_label("segoy:spec") and has_label($answered)) | "revise-spec"
      elif all(.labels[]; .name == "state:inbox" or (.name | test("^(state|kind|segoy):") | not)) then
        select(by_owner and (.created_at | due) and (.body | blocks | length == 0)) | "triage"
      else select(has_label($answered) or has_label("state:needs-input") or has_label("kind:self")) | "reply" end) as $w
    | select(.comments > 0 or $w != "reply") | "\($w) \(.number) \(idea // "-") \(.html_url) \(.created_at)"' "$T/open"
  : > "$T/captures"
  while read -r what n id url created <&4; do
    if [ "$what" = revise-spec ]; then talk "$T/c" "$brain" "$n"; else fetch "$T/c" "repos/$brain/issues/$n/comments"; fi
    if [ "$what" = triage ]; then
      # shellcheck disable=SC2016
      q "$T/line" 'select(all(.[] | select(trusted); .body | blocks | length == 0)) | "\($created) triage - \($url)"' \
        --arg created "$created" --arg url "$url" "$T/c"
      cat "$T/line" >> "$T/captures"
    else
      # shellcheck disable=SC2016
      q "$T/line" '(if $id != "-" then $id else [.[] | select(agent) | runs[] | .idea | strings][0] // "-" end) as $i
        | unanswered($created) | "\(.) \($what) \($i) \($url)"' \
        --arg created "$created" --arg url "$url" --arg what "$what" --arg id "$id" "$T/c"
      cat "$T/line" >> "$T/todo"
    fi
  done 4< "$T/list"
  # Up to 5 replies (spec PRs first) and 5 captures.
  {
    grep ' revise-spec ' "$T/todo" | sort
    grep ' reply ' "$T/todo" | sort
  } > "$T/replies"
  sort "$T/captures" > "$T/sorted"
  if [ ! -s "$T/replies" ] && [ ! -s "$T/sorted" ]; then echo "nothing: no unhandled reply and no untriaged capture"; exit 0; fi
  { head -n 5 "$T/replies"; head -n 5 "$T/sorted"; } | awk '{ print "todo", $2, $3, $4, "since", $1 }'
  sed 1,5d "$T/replies" > "$T/rest"; sed 1,5d "$T/sorted" >> "$T/rest"
  [ ! -s "$T/rest" ] || echo "waiting $(grep -c . "$T/rest")"
  ;;

plan)
  paused "$brain"; paused "$project"
  fetch "$T/src" "repos/$brain/issues?state=closed&labels=segoy:spec,target:${project#*/}"
  # The result is a segoy:plan PR, or a segoy:product PR for an external builder.
  fetch "$T/plans" "repos/$project/issues?state=all&labels=segoy:plan"
  fetch "$T/products" "repos/$project/issues?state=all&labels=segoy:product"
  jq -s add "$T/plans" "$T/products" > "$T/res" || die "cannot read the plan PRs of $project"
  q "$T/list" "$CANDIDATES" --argjson replan true --slurpfile res "$T/res" "$T/src"
  if [ -s "$T/list" ]; then
    idea_issues "$brain" triaged specced needs-input
    while read -r n id url when closed <&4; do
      line=$(grep "^$id " "$T/ideas" | head -n 1)
      [ -n "$line" ] || continue   # parked, rejected, already promoted, or no such issue
      issue=${line##* }; st=${line#* }; st=${st% *}
      fetch "$T/c" "repos/$brain/issues/$n/comments"
      # needs-input means a stopped run or a question; only the owner's retry on the spec PR passes it.
      # shellcheck disable=SC2016
      q "$T/line" '($issue[0] | [failed(["plan", "promote"]) | select(. != null and . > $when)][0]) as $f
        | ($issue[0] | replanned) as $p | retried as $r
        | (if $st == "needs-input" then $r | select(. != null and . >= ($p // "")) else [$p, $r] | max end) as $go
        | verdict($when; [$f, (if $closed == "-" then null else $closed end)] | max; $go) | "\(.) plan \($id) \($url)"' \
        --slurpfile issue "$T/issue-$issue" --arg st "$st" --arg when "$when" --arg closed "$closed" --arg id "$id" --arg url "$url" "$T/c"
      cat "$T/line" >> "$T/todo"
    done 4< "$T/list"
  fi
  finish "every merged spec has its plan" 1
  ;;

implement|retro)
  paused "$project"
  if [ "$mode" = implement ]; then src=plan res=impl what=build; else src=impl res=retro what=retro; fi
  fetch "$T/src" "repos/$project/issues?state=closed&labels=segoy:$src"
  fetch "$T/res" "repos/$project/issues?state=all&labels=segoy:$res"
  q "$T/list" "$CANDIDATES" --argjson replan false --slurpfile res "$T/res" "$T/src"
  if [ "$mode" = retro ] && [ -s "$T/list" ]; then
    # A retro file on the default branch counts as done, whoever wrote it.
    call "repos/$project/contents/docs/retros" || echo '[]' > "$T/page"
    jq -r '.[].name' "$T/page" > "$T/files" || die "cannot read docs/retros of $project"
  fi
  while read -r n id url when closed <&4; do
    if [ "$mode" = retro ] && grep -q "^${id}[-.]" "$T/files"; then continue; fi
    fetch "$T/c" "repos/$project/issues/$n/comments"
    # shellcheck disable=SC2016
    q "$T/line" '[failed([$skill]), (if $closed == "-" then null else $closed end)] as $b
      | verdict($when; $b | max; retried) | "\(.) \($what) \($id) \($url)"' \
      --arg skill "$mode" --arg what "$what" --arg when "$when" --arg closed "$closed" --arg id "$id" --arg url "$url" "$T/c"
    cat "$T/line" >> "$T/todo"
  done 4< "$T/list"
  if [ "$mode" = implement ]; then
    # Gate 2 PRs that still wait for a revision. A run that started has removed the label.
    # shellcheck disable=SC2016
    q "$T/list" '.[] | select(.state == "open" and has_label($answered)) | "\(.number) \(idea // "-") \(.html_url) \(.created_at)"' "$T/res"
    while read -r n id url created <&4; do
      talk "$T/c" "$project" "$n"
      # shellcheck disable=SC2016
      q "$T/line" 'unanswered($created) | select(age >= $min) | "\(.) revise \($id) \($url)"' \
        --arg created "$created" --arg id "$id" --arg url "$url" "$T/c"
      cat "$T/line" >> "$T/todo"
    done 4< "$T/list"
    finish "every merged plan is built, and no Gate 2 PR waits for a revision" 1
  fi
  finish "every merged implementation has its retro" 1
  ;;

gate-sync)
  paused "$brain"
  for l in plan product impl retro; do
    fetch "$T/$l" "repos/$project/issues?state=closed&labels=segoy:$l"
  done
  # shellcheck disable=SC2016
  q "$T/closed" '[(($plan[0] + $product[0])[] | .gate = "gate1"), ($impl[0][] | .gate = "gate2"),
      ($retro[0][] | select(merged and (reports | length > 0)) | .gate = (if final_report then "final" else "report" end))
    | .idea = idea | select(.pull_request and .idea and (.closed_at | due))]' -n --slurpfile plan "$T/plan" \
    --slurpfile product "$T/product" --slurpfile impl "$T/impl" --slurpfile retro "$T/retro"
  if [ "$(jq length "$T/closed")" -gt 0 ]; then
    since=$(jq -nr --argjson t "$((now - MAX_AGE))" '$t | todateiso8601')
    fetch "$T/c" "repos/$brain/issues/comments?since=$since"
    # Handled: a gate-sync comment that links the PR, or (older ones have no link) one for the idea after the close.
    # shellcheck disable=SC2016
    q "$T/list" '[$c[0][] | select(agent) | .run = (runs | map(select(.skill | tostring | ltrimstr("segoy-") == "gate-sync"))[0]) | select(.run)
        | .prs = [.body | scan("(?i)" + $project + "(?:/pull/|#)([0-9]+)") | .[0] | tonumber]] as $done
      | sort_by(.closed_at)[] | . as $pr
      | select(any($done[]; (.prs | index($pr.number)) or (.prs == [] and .run.idea == $pr.idea and .created_at >= $pr.closed_at)) | not)
      | "\(.closed_at) \(.gate) \(.idea) \(.html_url)"' --slurpfile c "$T/c" --arg project "$project" "$T/closed"
    if [ -s "$T/list" ]; then
      idea_issues "$brain" promoted building
      # The issue must be in the state the PR expects. Gate 2 and reports may follow a Gate 1 that is
      # synced just before them, and a report that is not the last one leaves the idea in building.
      awk 'NR == FNR { state[$1] = $2; next }
           state[$3] == ($2 == "gate1" ? "promoted" : "building") {
             print $1, "gate-sync", $3, $4
             state[$3] = $2 == "gate1" || $2 == "report" ? "building" : "" }' \
        "$T/ideas" "$T/list" > "$T/todo"
    fi
  fi
  finish "every closed gate PR and report is in the brain" 5
  ;;
esac
