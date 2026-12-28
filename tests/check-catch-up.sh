#!/bin/sh
# shellcheck disable=SC2016  # $x in single quotes is jq syntax, backticks are literal Markdown.
# check-catch-up.sh — catch-up.sh finds each step that never started, once, and never a step
# that did (issue #56, ADR-027). GitHub is tests/fixtures/catch-up/gh, a fake that answers from
# a JSON file. Also checks that the skills and tasks use the script. Run from the repo root.
#   Usage: check-catch-up.sh [-v]     -v prints passing cases too
set -u
F=$(pwd)/tests/fixtures/catch-up
verbose=${1:-}
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0 cases=0
bad() { echo "FAIL $*"; fail=1; }

# Two checkouts side by side, as in a two-repo session.
mkdir -p "$W/bin" "$W/repos/brain/.segoy" "$W/repos/app/.segoy"
cp "$F/gh" "$W/bin/gh"
for r in brain app; do
  mkdir -p "$W/repos/$r/.claude/scripts"
  cp kit/common/.claude/scripts/catch-up.sh "$W/repos/$r/.claude/scripts/"
done
printf 'owner: Example   # the owner\nbrain_repo: example/brain\nanswer_label: answered\n' > "$W/repos/brain/.segoy/config.yml"
printf 'owner: example\nproject_repo: "example/app"\n' > "$W/repos/app/.segoy/config.yml"
export PATH="$W/bin:$PATH" FAKE_WORLD="$W/world.json" FAKE_LOG="$W/log" SEGOY_RETRY_WAIT=0
export SEGOY_NOW=2026-01-10T12:00:00Z

# jq helpers for building a world. Default author: the owner. ID A is I-20260101-1, B is I-20260102-1.
DEFS='
def A: "I-20260101-1"; def B: "I-20260102-1"; def C: "I-20260103-1";
def item(n; title; labels; at): {number: n, title: title, labels: (labels | map({name: .})), state: "open", body: "text",
  created_at: at, updated_at: at, closed_at: null, user: {login: "example", type: "User"}, html_url: "u/\(n)"};
def issue(n; labels; at): item(n; "a capture"; labels; at);
def open(n; lab; id; at): item(n; "T (\(id))"; [lab]; at) + {pull_request: {merged_at: null}};
def closed(n; lab; id; at): open(n; lab; id; "2025-12-01T00:00:00Z") + {state: "closed", closed_at: at, updated_at: at};
def merged(n; lab; id; at): closed(n; lab; id; at) | .pull_request.merged_at = at;
def tagged(l): .labels += [{name: l}];
def spec(n; id; at): merged(n; "segoy:spec"; id; at) | tagged("target:app");
def said(at; text): {created_at: at, body: text, user: {login: "example", type: "User"}};
def block(b): "\n```segoy\n\(b | tojson)\n```\n";
def ran(at; skill; outcome; id): said(at; "Done." + block({v: 1, kind: "run", skill: skill, outcome: outcome, idea: id}));
def by(who): .user.login = who;
def idea(n; id; state): {items: [issue(n; ["kind:idea", "state:" + state]; "2025-12-20T00:00:00Z")],
  comments: {"\(n)": [ran("2025-12-20T00:10:00Z"; "segoy-triage"; "ok"; id)]}};
def report(id; final): {v: 1, kind: "report", idea: id, finished: ["x"], version: "1", final: final, proposals: []};
def retro(n; id; at; text): merged(n; "segoy:retro"; id; at) | .body = text;
def paused: issue(99; ["segoy:paused"]; "2025-01-01T00:00:00Z");
def w(brain; app): {"example/brain": ({items: [], comments: {}} + brain), "example/app": ({items: [], comments: {}} + app)};
def day(n): "2026-01-\(if n < 10 then "0" else "" end)\(n)T08:00:00Z";
def fresh: "2026-01-10T11:00:00Z";
'
run() { # MODE [options]
  m=$1; shift; : > "$FAKE_LOG"
  case $m in implement|retro) d=app ;; *) d=brain ;; esac
  sh "$W/repos/$d/.claude/scripts/catch-up.sh" "$m" "$@" 2> "$W/err"
}
# t DESC MODE WORLD EXPECTED — EXPECTED is the exact output; "nothing" and "paused" match by first word.
t() {
  cases=$((cases + 1))
  jq -n "$DEFS$3" > "$FAKE_WORLD" || { bad "$1: bad world"; return; }
  got=$(run "$2"); rc=$?
  case $4 in nothing|paused) short=${got%%:*} ;; *) short=$got ;; esac
  if [ "$rc" -ne 0 ] || [ "$short" != "$4" ]; then
    bad "$2: $1 (exit $rc)"; printf '  want: %s\n  got:  %s\n' "$4" "$got"; cat "$W/err"
  elif [ -n "$verbose" ]; then echo "pass $2: $1"; fi
}

# --- respond --------------------------------------------------------------------------------
t "nothing open" respond 'w({}; {})' nothing
t "missed capture" respond 'w({items: [issue(1; []; day(9))]}; {})' "todo triage - u/1 since 2026-01-09T08:00:00Z"
t "missed capture still in state:inbox" respond 'w({items: [issue(1; ["state:inbox"]; day(9))]}; {})' "todo triage - u/1 since 2026-01-09T08:00:00Z"
t "capture an event run may be working on" respond 'w({items: [issue(1; []; fresh)]}; {})' nothing
t "capture from before the window" respond 'w({items: [issue(1; []; "2025-12-20T00:00:00Z")]}; {})' nothing
t "triaged capture" respond 'w({items: [issue(1; ["kind:note"]; day(9))]}; {})' nothing
t "triage failed and said so" respond 'w({items: [issue(1; []; day(9))], comments: {"1": [ran(day(9); "segoy-triage"; "failed"; null)]}}; {})' nothing
t "someone else'\''s issue" respond 'w({items: [issue(1; []; day(9)) | by("stranger")]}; {})' nothing
t "stranger cannot hide a capture with a block" respond 'w({items: [issue(1; []; day(9))], comments: {"1": [ran(day(9); "segoy-triage"; "ok"; null) | by("stranger")]}}; {})' \
  "todo triage - u/1 since 2026-01-09T08:00:00Z"
t "lint report without its label" respond 'w({items: [issue(1; []; day(9)) | .body = ran(day(9); "segoy-lint"; "ok"; null).body]}; {})' nothing
t "answer without the label" respond 'w(idea(1; A; "needs-input") | .comments["1"] += [said(day(9); "phone")]; {})' "todo reply I-20260101-1 u/1 since 2026-01-09T08:00:00Z"
t "command whose event was lost" respond 'w(idea(1; A; "triaged") | .items[0] |= tagged("answered") | .comments["1"] += [said(day(9); "/spec")]; {})' \
  "todo reply I-20260101-1 u/1 since 2026-01-09T08:00:00Z"
t "reply already handled" respond 'w(idea(1; A; "needs-input") | .comments["1"] += [said(day(8); "phone"), ran(day(9); "segoy-respond"; "ok"; A)]; {})' nothing
t "stranger'\''s reply" respond 'w(idea(1; A; "needs-input") | .comments["1"] += [said(day(9); "phone") | by("stranger")]; {})' nothing
t "comments on a spec PR" respond 'w({items: [open(5; "segoy:spec"; A; day(8)) | tagged("answered")], comments: {"5": [said(day(9); "shorter")]}}; {})' \
  "todo revise-spec I-20260101-1 u/5 since 2026-01-09T08:00:00Z"
t "review on a spec PR" respond 'w({items: [open(5; "segoy:spec"; A; day(8)) | tagged("answered") | .reviews = [said(null; "shorter") | .submitted_at = day(9)]]}; {})' \
  "todo revise-spec I-20260101-1 u/5 since 2026-01-09T08:00:00Z"
t "seven captures, five now" respond 'w({items: [range(1; 8) as $n | issue($n; []; day($n))]}; {})' "$(
  for n in 1 2 3 4 5; do echo "todo triage - u/$n since 2026-01-0${n}T08:00:00Z"; done; echo "waiting 2")"
t "more than one page of issues" respond 'w({items: ([range(100; 330) as $n | issue($n; ["kind:note"]; day(1))] + [issue(1; []; day(9))])}; {})' "todo triage - u/1 since 2026-01-09T08:00:00Z"
t "paused" respond 'w({items: [paused, issue(1; []; day(9))]}; {})' paused

# --- plan -----------------------------------------------------------------------------------
SPEC='items: [spec(5; A; day(9))]'
merge='def with(x): .items += (x.items // []) | .comments += (x.comments // {}); '
P="$merge"'w(idea(1; A; "triaged") | with({'"$SPEC"'}); {})'
t "nothing merged" plan 'w({}; {})' nothing
t "missed spec merge" plan "$P" "todo plan I-20260101-1 u/5 since 2026-01-09T08:00:00Z"
t "spec for another project" plan "$merge"'w(idea(1; A; "triaged") | with({items: [spec(5; A; day(9)) | .labels[1].name = "target:other"]}); {})' nothing
t "fresh merge" plan "$merge"'w(idea(1; A; "triaged") | with({items: [spec(5; A; fresh)]}); {})' nothing
t "spec closed, not merged" plan "$merge"'w(idea(1; A; "triaged") | with({items: [closed(5; "segoy:spec"; A; day(9)) | tagged("target:app")]}); {})' nothing
for s in open merged closed; do
  case $s in open) at='day(9)' ;; *) at='day(10)' ;; esac
  t "plan PR exists ($s)" plan "$P"' | .["example/app"].items = ['"$s"'(7; "segoy:plan"; A; '"$at"')]' nothing
done
t "idea parked since" plan "$merge"'w(idea(1; A; "parked") | with({'"$SPEC"'}); {})' nothing
for s in failed stopped; do
  t "promotion $s and said so" plan "$P"' | .["example/brain"].comments["1"] += [ran(day(10); "segoy-promote"; "'"$s"'"; A)]' nothing
done
R="$merge"'w(idea(1; A; "needs-input") | with({'"$SPEC"'}) | .comments["1"] += [ran("2026-01-09T09:00:00Z"; "segoy-promote"; "stopped"; A)] | .comments["5"] = [said(day(10); X)]; {})'
t "retry on the spec PR after a stopped promotion" plan "def X: \"Retry\"; $R" "todo plan I-20260101-1 u/5 since 2026-01-10T08:00:00Z"
t "other words are not a retry" plan "def X: \"Retry logic is missing here\"; $R" nothing
RP='def dec(at): ran(at; "segoy-respond"; "ok"; A) | .body += block({v: 1, kind: "decision", idea: A, gate: "plan", outcome: "changed", reason: "x"}); '"$merge"
t "replan after a closed plan PR, spec merged long ago" plan "$RP"'w(idea(1; A; "specced") | with({items: [spec(5; A; "2025-11-01T00:00:00Z")]}) | .comments["1"] += [dec(day(10))];
  {items: [closed(7; "segoy:plan"; A; day(9))]})' "todo plan I-20260101-1 u/5 since 2026-01-10T08:00:00Z"
t "replanned, and that plan was closed too" plan "$RP"'w(idea(1; A; "specced") | with({'"$SPEC"'}) | .comments["1"] += [dec(day(9))];
  {items: [closed(7; "segoy:plan"; A; day(8)), closed(8; "segoy:plan"; A; day(10))]})' nothing
for s in open merged closed; do
  case $s in open) at='day(9)' ;; *) at='day(10)' ;; esac
  t "product PR exists ($s)" plan "$P"' | .["example/app"].items = ['"$s"'(7; "segoy:product"; A; '"$at"')]' nothing
done
t "replan after a closed product PR, spec merged long ago" plan "$RP"'w(idea(1; A; "specced") | with({items: [spec(5; A; "2025-11-01T00:00:00Z")]}) | .comments["1"] += [dec(day(10))];
  {items: [closed(7; "segoy:product"; A; day(9))]})' "todo plan I-20260101-1 u/5 since 2026-01-10T08:00:00Z"
t "unparked after a closed product PR, nobody asked for a new plan" plan "$merge"'w(idea(1; A; "triaged") | with({'"$SPEC"'});
  {items: [closed(7; "segoy:product"; A; day(10))]})' nothing
t "two missed merges, oldest first" plan "$merge"'w(idea(1; A; "triaged") | with(idea(2; B; "specced")) | with({items: [spec(5; A; day(9)), spec(6; B; day(8))]}); {})' \
  "todo plan I-20260102-1 u/6 since 2026-01-08T08:00:00Z
waiting 1"
t "brain paused" plan "$P"' | .["example/brain"].items += [paused]' paused
t "project paused" plan "$P"' | .["example/app"].items += [paused]' paused

# --- gate-sync ------------------------------------------------------------------------------
G='w(idea(1; A; "promoted"); {items: [merged(7; "segoy:plan"; A; day(9))]})'
t "nothing closed" gate-sync 'w(idea(1; A; "promoted"); {})' nothing
t "missed Gate 1 merge" gate-sync "$G" "todo gate-sync I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
t "missed Gate 1 close" gate-sync 'w(idea(1; A; "promoted"); {items: [closed(7; "segoy:plan"; A; day(9))]})' "todo gate-sync I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
t "missed Gate 2 merge" gate-sync 'w(idea(1; A; "building"); {items: [merged(8; "segoy:impl"; A; day(9))]})' "todo gate-sync I-20260101-1 u/8 since 2026-01-09T08:00:00Z"
t "both gates missed, in order" gate-sync 'w(idea(1; A; "promoted"); {items: [merged(8; "segoy:impl"; A; day(9)), merged(7; "segoy:plan"; A; day(8))]})' \
  "todo gate-sync I-20260101-1 u/7 since 2026-01-08T08:00:00Z
todo gate-sync I-20260101-1 u/8 since 2026-01-09T08:00:00Z"
t "fresh close" gate-sync 'w(idea(1; A; "promoted"); {items: [merged(7; "segoy:plan"; A; fresh)]})' nothing
t "comment links the PR" gate-sync "$G"' | .["example/brain"].comments["1"] += [ran(day(9); "segoy-gate-sync"; "ok"; A) | .body += "https://github.com/example/app/pull/7"]' nothing
t "comment links another PR" gate-sync "$G"' | .["example/brain"].comments["1"] += [ran(day(10); "segoy-gate-sync"; "ok"; A) | .body += "https://github.com/example/app/pull/71"]' \
  "todo gate-sync I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
t "older comment without a link" gate-sync "$G"' | .["example/brain"].comments["1"] += [ran(day(10); "segoy-gate-sync"; "asked"; A)]' nothing
t "idea moved on by hand" gate-sync 'w(idea(1; A; "parked"); {items: [merged(7; "segoy:plan"; A; day(9))]})' nothing
t "no brain issue for the ID" gate-sync 'w({}; {items: [merged(7; "segoy:plan"; A; day(9))]})' nothing
t "six closed, five now" gate-sync 'def id($n): "I-2026010\($n)-1"; w({items: [range(1; 7) as $n | idea($n; id($n); "promoted").items[0]], comments: ([range(1; 7) as $n | idea($n; id($n); "promoted").comments] | add)};
  {items: [range(1; 7) as $n | merged(10 + $n; "segoy:plan"; id($n); day($n))]})' "$(
  for n in 1 2 3 4 5; do echo "todo gate-sync I-2026010$n-1 u/1$n since 2026-01-0${n}T08:00:00Z"; done; echo "waiting 1")"
t "paused" gate-sync "$G"' | .["example/brain"].items += [paused]' paused

# External builder: product plans and reports (#55).
g7="todo gate-sync I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
g8="todo gate-sync I-20260101-1 u/8 since 2026-01-10T08:00:00Z"
t "missed product merge" gate-sync 'w(idea(1; A; "promoted"); {items: [merged(7; "segoy:product"; A; day(9))]})' "$g7"
t "missed product close" gate-sync 'w(idea(1; A; "promoted"); {items: [closed(7; "segoy:product"; A; day(9))]})' "$g7"
t "product merge already in the brain" gate-sync 'w(idea(1; A; "building"); {items: [merged(7; "segoy:product"; A; day(9))]})' nothing
# r DESC STATE BODY EXPECTED — one merged retro with BODY (jq) for an idea in STATE.
r() { t "$1" gate-sync "w(idea(1; A; \"$2\"); {items: [retro(7; A; day(9); $3)]})" "$4"; }
r "final report" building '"Text." + block(report(A; true))' "$g7"
r "report that is not the last one" building '"Text." + block(report(A; false))' "$g7"
r "report with Windows line ends" building 'block(report(A; true)) | gsub("\n"; "\r\n")' "$g7"
r "report that is not valid JSON" building '"\n```segoy\n{\"kind\": \"report\", \"final\": tru\n```\n"' "$g7"
r "report for another ID" building 'block(report(B; true))' "$g7"
r "Segoy'\''s own retro" building 'ran(day(9); "segoy-retro"; "ok"; A).body' nothing
r "own retro that shows a report as an example" building '"\n````markdown" + block(report(A; true)) + "````\n" + ran(day(9); "segoy-retro"; "ok"; A).body' nothing
r "own retro whose run block mentions a report" building 'block({v: 1, kind: "run", skill: "segoy-retro", next: "kind: report comes later"})' nothing
r "report after an example of one" building '"\n````markdown" + block(report(B; false)) + "````\n" + block(report(A; true))' "$g7"
r "report whose block is never closed" building '"\n```segoy\n" + (report(A; true) | tojson)' "$g7"
r "two reports in one PR" building 'block(report(A; false)) + block(report(A; true))' "$g7"
r "own retro without any block" building '"The report kind is not used."' nothing
r "retro with no body" building null nothing
r "report while the idea is parked" parked 'block(report(A; false))' nothing
r "report while the idea waits for an answer" needs-input 'block(report(A; true))' nothing
t "builder: segoy, both gates and the retro missed" gate-sync 'w(idea(1; A; "promoted"); {items: [merged(7; "segoy:plan"; A; day(8)), merged(8; "segoy:impl"; A; day(9)),
  retro(9; A; day(10); ran(day(10); "segoy-retro"; "ok"; A).body)]})' "todo gate-sync I-20260101-1 u/7 since 2026-01-08T08:00:00Z
todo gate-sync I-20260101-1 u/8 since 2026-01-09T08:00:00Z"
t "report closed without merging" gate-sync 'w(idea(1; A; "building"); {items: [retro(7; A; day(9); block(report(A; true))) | .pull_request.merged_at = null]})' nothing
t "fresh report" gate-sync 'w(idea(1; A; "building"); {items: [retro(7; A; fresh; block(report(A; true)))]})' nothing
two() { echo "{items: [retro(8; A; day(10); block(report(A; $2))), retro(7; A; day(9); $1)]}"; }
t "two reports, in order" gate-sync "w(idea(1; A; \"building\"); $(two 'block(report(A; false))' true))" "$g7
$g8"
t "report after a broken one" gate-sync "w(idea(1; A; \"building\"); $(two 'block(report(B; true))' true))" "$g7
$g8"
t "nothing after the last report" gate-sync "w(idea(1; A; \"building\"); $(two 'block(report(A; true))' false))" "$g7"
t "first report recorded, second missed" gate-sync "w(idea(1; A; \"building\") | .comments[\"1\"] += [ran(day(9); \"segoy-gate-sync\"; \"ok\"; A) | .body += \"https://github.com/example/app/pull/7\"]; $(two 'block(report(A; false))' false))" "$g8"
t "broken report recorded once" gate-sync 'w(idea(1; A; "building") | .comments["1"] += [ran(day(9); "segoy-gate-sync"; "failed"; A) | .body += "https://github.com/example/app/pull/7"];
  {items: [retro(7; A; day(9); block(report(B; true)))]})' nothing
t "product merge and report both missed, in order" gate-sync 'w(idea(1; A; "promoted"); {items: [retro(8; A; day(10); block(report(A; true))), merged(7; "segoy:product"; A; day(9))]})' "$g7
$g8"

# --- implement and retro: the same rules, one step further ----------------------------------
for m in implement retro; do
  case $m in
    implement) src=segoy:plan res=segoy:impl what=build ;;
    retro) src=segoy:impl res=segoy:retro what=retro ;;
  esac
  S='merged(7; "'"$src"'"; A; day(9))'
  t "nothing merged" $m 'w({}; {})' nothing
  t "missed merge" $m "w({}; {items: [$S]})" "todo $what I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
  t "fresh merge" $m "w({}; {items: [$S | .pull_request.merged_at = fresh | .updated_at = fresh]})" nothing
  t "older than the window" $m "w({}; {items: [merged(7; \"$src\"; A; \"2025-12-20T00:00:00Z\")]})" nothing
  t "closed without merging" $m "w({}; {items: [closed(7; \"$src\"; A; day(9))]})" nothing
  t "result PR open" $m "w({}; {items: [$S, open(8; \"$res\"; A; day(9))]})" nothing
  t "result PR merged" $m "w({}; {items: [$S, merged(8; \"$res\"; A; day(10))]})" nothing
  t "result PR closed" $m "w({}; {items: [$S, closed(8; \"$res\"; A; day(10))]})" nothing
  t "result PR of another idea" $m "w({}; {items: [$S, closed(8; \"$res\"; B; day(10))]})" "todo $what I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
  for s in failed stopped; do
    t "run $s and said so" $m "w({}; {items: [$S], comments: {\"7\": [ran(day(10); \"segoy-$m\"; \"$s\"; A)]}})" nothing
  done
  t "stranger cannot block with a run block" $m "w({}; {items: [$S], comments: {\"7\": [ran(day(10); \"segoy-$m\"; \"failed\"; A) | by(\"stranger\")]}})" \
    "todo $what I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
  RT="comments: {\"7\": [ran(\"2026-01-09T09:00:00Z\"; \"segoy-$m\"; \"failed\"; A), said(fresh; \"/retry\\r\\nplease\")]}"
  t "retry after a failed run, at once" $m "w({}; {items: [$S], $RT})" "todo $what I-20260101-1 u/7 since 2026-01-10T11:00:00Z"
  t "retry after a closed PR, merged long ago" $m "w({}; {items: [merged(7; \"$src\"; A; \"2025-11-01T00:00:00Z\") | .updated_at = fresh, closed(8; \"$res\"; A; day(10))], $RT})" \
    "todo $what I-20260101-1 u/7 since 2026-01-10T11:00:00Z"
  t "retry used up: the new PR is open" $m "w({}; {items: [$S, closed(8; \"$res\"; A; day(9)), open(9; \"$res\"; A; fresh)], $RT})" nothing
  t "retry used up: the new PR was closed" $m "w({}; {items: [$S, closed(8; \"$res\"; A; \"2026-01-10T11:30:00Z\")], $RT})" nothing
  t "stranger cannot retry" $m "w({}; {items: [$S, closed(8; \"$res\"; A; day(10))], comments: {\"7\": [said(fresh; \"retry\") | by(\"stranger\")]}})" nothing
  t "two missed, oldest first" $m "w({}; {items: [$S, merged(6; \"$src\"; B; day(8))]})" "todo $what I-20260102-1 u/6 since 2026-01-08T08:00:00Z
waiting 1"
  t "paused" $m "w({}; {items: [paused, $S]})" paused
  echo "builder: external  # another tool" >> "$W/repos/app/.segoy/config.yml"
  t "builder: external" $m "w({}; {items: [$S]})" nothing
  [ ! -s "$FAKE_LOG" ] || bad "$m: calls GitHub although the builder is external"
  sed -i 's/^builder: external.*/builder: segoy/' "$W/repos/app/.segoy/config.yml"
  t "builder: segoy" $m "w({}; {items: [$S]})" "todo $what I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
  sed -i '/^builder:/d' "$W/repos/app/.segoy/config.yml"
done
t "retro file exists without a PR" retro 'w({}; {items: [merged(7; "segoy:impl"; A; day(9))], retros: ["README.md", "I-20260101-1-x.md"]})' nothing
t "retro file of a similar ID" retro 'w({}; {items: [merged(7; "segoy:impl"; A; day(9))], retros: ["I-20260101-11-x.md"]})' "todo retro I-20260101-1 u/7 since 2026-01-09T08:00:00Z"
V='items: [open(8; "segoy:impl"; A; day(8)) | tagged("answered")]'
t "Gate 2 comments whose event was lost" implement 'w({}; {'"$V"', comments: {"8": [said(day(9); "smaller buttons")]}})' "todo revise I-20260101-1 u/8 since 2026-01-09T08:00:00Z"
t "Gate 2 line comments" implement 'w({}; {items: [open(8; "segoy:impl"; A; day(8)) | tagged("answered") | .lines = [said(day(9); "typo")]]})' "todo revise I-20260101-1 u/8 since 2026-01-09T08:00:00Z"
t "Gate 2 comments just now" implement 'w({}; {'"$V"', comments: {"8": [said(fresh; "smaller buttons")]}})' nothing
t "Gate 2 comments already handled" implement 'w({}; {'"$V"', comments: {"8": [said(day(9); "smaller buttons"), ran(day(10); "segoy-implement"; "ok"; A)]}})' nothing

# --- once found and done, never again ---------------------------------------------------------
for m in implement retro; do
  case $m in implement) src=segoy:plan res=segoy:impl ;; retro) src=segoy:impl res=segoy:retro ;; esac
  jq -n "$DEFS"'w({}; {items: [merged(7; "'"$src"'"; A; day(9))]})' > "$FAKE_WORLD"
  case $(run $m) in "todo "*) ;; *) bad "$m: first catch-up run finds nothing" ;; esac
  jq "$DEFS"'.["example/app"].items += [open(8; "'"$res"'"; A; "2026-01-10T12:30:00Z")]' "$FAKE_WORLD" > "$W/next" && mv "$W/next" "$FAKE_WORLD"
  case $(SEGOY_NOW=2026-01-11T12:00:00Z run $m) in nothing:*) ;; *) bad "$m: the next run does the step again" ;; esac
done

# --- errors are never "nothing to do" -----------------------------------------------------------
ALL="$merge"'w(idea(1; A; "triaged") | with(idea(2; B; "promoted")) | with({'"$SPEC"'}); {items: [merged(7; "segoy:plan"; B; day(9)), merged(8; "segoy:impl"; C; day(9))]})'
jq -n "$DEFS$ALL" > "$FAKE_WORLD"
# e DESC MODE [options] — must exit 2 with an error and no output.
e() {
  desc=$1; shift; cases=$((cases + 1))
  got=$(run "$@"); rc=$?
  { [ "$rc" -eq 2 ] && [ -z "$got" ] && grep -q '^catch-up.sh: error: ' "$W/err"; } || { bad "$1: $desc: exit $rc, output: $got"; cat "$W/err"; }
}
for m in respond plan gate-sync implement retro; do
  run "$m" > /dev/null; sort -u "$FAKE_LOG" > "$W/calls"
  while read -r c <&5; do
    case $c in *docs/retros*) continue ;; esac   # not found is fine there; covered below
    FAKE_FAIL=$c e "call fails: $c" "$m"
  done 5< "$W/calls"
  FAKE_GARBAGE=1 e "answer is not a list" "$m"
done
FAKE_FAIL=docs/retros e "retro files cannot be read" retro
e "repo not found or no access" implement --project example/gone
mkdir -p "$W/repos/two/.segoy"; echo 'project_repo: example/two' > "$W/repos/two/.segoy/config.yml"
e "two project checkouts" plan
cases=$((cases + 1)); case $(run plan --project example/app) in "todo plan "*) ;; *) bad "plan: --project does not settle which project" ;; esac
rm -rf "$W/repos/two"; mv "$W/repos/app/.segoy/config.yml" "$W/app.yml"
e "no project checkout" gate-sync
e "no config" implement
mv "$W/app.yml" "$W/repos/app/.segoy/config.yml"
echo 'builder: extrenal' >> "$W/repos/app/.segoy/config.yml"
e "misspelt builder" implement
sed -i '/^builder:/d' "$W/repos/app/.segoy/config.yml"
run nonsense > /dev/null; [ $? -eq 2 ] || bad "unknown mode is not refused"

# --- skills, tasks and docs use it ----------------------------------------------------------------
# has FILE TEXT — FILE contains TEXT (fixed string).
has() { grep -qF -- "$2" "$1" || bad "$1 does not say: $2"; }
B=kit/brain/.claude/skills J=kit/project/.claude/skills
for x in "$B/segoy-respond:respond" "$B/segoy-plan:plan" "$B/segoy-gate-sync:gate-sync" "$J/segoy-implement:implement" "$J/segoy-retro:retro"; do
  s=${x%:*}/SKILL.md m=${x##*:}
  has "$s" ".claude/scripts/catch-up.sh $m\`"
  has "$s" 'Do this before reading anything else.'
  has "$s" 'On `paused:` or `nothing:`, end the run at once: post nothing, change nothing.'
  has "$s" 'an error is not "nothing to do"'
  has "$s" '`"trigger": "catch-up"`'
  ! grep -q '\*\*Run now\*\* (no' "$s" || bad "$s still has its old Run now rule"
  [ "$(wc -l < "$s")" -le 150 ] || bad "$s is over 150 lines"
done
for s in "$B/segoy-promote/SKILL.md" "$J/segoy-implement/SKILL.md" "$J/segoy-retro/SKILL.md"; do has "$s" '**Look again**'; done
has "$B/segoy-triage/SKILL.md" 'labelled `kind:idea`, and those labelled `kind:task`, **updated** today'
for f in brain-gate-sync brain-plan-promote project-implement project-retro; do
  has "tasks/$f.md" 'daily'
  has "tasks/$f.md" 'catch-up run'
done
for s in brain/.claude/skills/segoy-respond brain/.claude/skills/segoy-gate-sync; do
  has "kit/$s/SKILL.md" 'comment `retry` on the merged Gate 1 PR'
done

# --- dry runs: at most five tool calls when there is nothing to do ------------------------------
for m in respond plan gate-sync implement retro; do
  n=$(awk -v h="## Empty run: $m" '$0 == h { on = 1; next } /^## / { on = 0 } on && /^[0-9]+\. /' "$F/transcript.md" | wc -l)
  { [ "$n" -ge 1 ] && [ "$n" -le 5 ]; } || bad "transcript: empty $m run has $n tool calls, want 1 to 5"
done

[ "$fail" -eq 0 ] && echo "ok   catch-up.sh ($cases cases)"
exit "$fail"
