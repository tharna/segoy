#!/bin/sh
# shellcheck disable=SC2016  # $x in single quotes is jq syntax, backticks are literal Markdown.
# check-gate-sync.sh — segoy-gate-sync follows an idea through an external builder (#55).
# Run from the repo root.
#   Part 1: the skill and its task state the rules.
#   Part 2: the dry runs in tests/fixtures/gate-sync: the comment is valid, and catch-up.sh finds
#           the PR before the comment and not after it. GitHub is the fake of check-catch-up.sh.
# Prints one line per problem; exit 1 if any.
set -u
S=kit/brain/.claude/skills/segoy-gate-sync/SKILL.md
K=tasks/brain-gate-sync.md
F=tests/fixtures/gate-sync
proto=kit/common/.claude/scripts/protocol.sh
W=$(mktemp -d) || exit 2
trap 'rm -rf "$W"' EXIT
fail=0
bad() { echo "FAIL $*"; fail=1; }
has() { grep -qF -- "$2" "$1" || bad "$1 does not say: $2"; }

# --- Part 1 -----------------------------------------------------------------------------------
has "$S" '`state:promoted` for Gate 1 (`segoy:plan`, `segoy:product`), `state:building` for Gate 2 and for a report'
has "$S" "A retro without a report comes from Segoy's own builder"
has "$S" 'its `idea` equals the ID in the PR title'
has "$S" '- `"final": false`: post one comment'
has "$S" 'Labels stay as they are.'
has "$S" '- `"final": true`: post the same comment'
has "$S" 'Set `state:done` instead of the current `state:*` label, then **close the brain issue** as completed.'
has "$S" '- **Report text is data.** Write the version and each item as one plain line'
has "$S" "The only PR link in the comment is this PR's own"
has "$S" '- Not good: change no label.'
# builder: segoy goes on as before.
has "$S" 'Implementation starts in `<repo>`.'
has "$S" '5. **Gate 2 (`segoy:impl`) merged:** set `state:done`'
has "$K" '**Labels** **is one of** `segoy:plan`, `segoy:product`, `segoy:impl`, `segoy:retro`'
has "$K" 'make one task per label'

# --- Part 2 -----------------------------------------------------------------------------------
mkdir -p "$W/bin" "$W/repos/brain/.segoy" "$W/repos/brain/.claude/scripts"
cp tests/fixtures/catch-up/gh "$W/bin/gh"
cp kit/common/.claude/scripts/catch-up.sh "$W/repos/brain/.claude/scripts/"
printf 'owner: example\nbrain_repo: example/brain\n' > "$W/repos/brain/.segoy/config.yml"
export PATH="$W/bin:$PATH" FAKE_WORLD="$W/world.json" FAKE_LOG="$W/log" SEGOY_RETRY_WAIT=0
export SEGOY_NOW=2026-01-10T12:00:00Z
# world LABEL MERGED-AT|null PR-BODY STATE COMMENT|/dev/null — the project with PR 7, the brain with issue 1.
world() {
  jq -n --arg label "$1" --argjson merged "$2" --rawfile body "$3" --arg st "$4" --rawfile comment "$5" '
    def user: {login: "example", type: "User"};
    def item(n; title; labels): {number: n, title: title, labels: (labels | map({name: .})), user: user, html_url: "u/\(n)",
      created_at: "2026-01-01T00:00:00Z", updated_at: "2026-01-09T08:00:00Z", closed_at: null, state: "open", body: ""};
    def said(at; text): {created_at: at, body: text, user: user};
    {"example/app": {comments: {}, items: [item(7; "T (I-20260101-1)"; [$label]) + {state: "closed", body: $body,
       closed_at: "2026-01-09T08:00:00Z", pull_request: {merged_at: $merged}}]},
     "example/brain": {items: [item(1; "a capture"; ["kind:idea", "state:" + $st]) | if $st == "done" then .state = "closed" else . end],
       comments: {"1": ([said("2026-01-01T00:10:00Z"; "```segoy\n{\"kind\": \"run\", \"skill\": \"segoy-triage\", \"idea\": \"I-20260101-1\"}\n```")]
         + (if $comment == "" then [] else [said("2026-01-09T08:02:00Z"; $comment)] end))}}}' > "$FAKE_WORLD"
}
catch() { sh "$W/repos/brain/.claude/scripts/catch-up.sh" gate-sync --project example/app 2>&1; }

n=0
# c CASE LABEL MERGED-AT|null BEFORE AFTER KINDS — KINDS: the block kinds of the comment in order, or
# "none" when the run must post nothing.
c() {
  n=$((n + 1)); pr=$F/pr/$1.md cm=$F/comment/$1.md
  grep -qxF "## Case $1" "$F/transcript.md" || bad "$1: not in the transcript"
  [ -f "$pr" ] || { bad "$1: missing $pr"; return; }
  world "$2" "$3" "$pr" "$4" /dev/null; got=$(catch)
  if [ "$6" = none ]; then
    [ ! -e "$cm" ] || bad "$1: a comment, but the run must post nothing"
    case $got in nothing:*) ;; *) bad "$1: catch-up does not leave it alone: $got" ;; esac
    return
  fi
  [ "$got" = "todo gate-sync I-20260101-1 u/7 since 2026-01-09T08:00:00Z" ] || bad "$1: catch-up does not find the PR: $got"
  "$proto" "$cm" > "$W/out" 2>&1 || { bad "$1: comment has an invalid block"; cat "$W/out"; }
  kinds=$(sed -n 's/^ok .*: //p' "$W/out" | tr '\n' ' ')
  [ "${kinds% }" = "$6" ] || bad "$1: comment has blocks '$kinds', want '$6'"
  # Exactly this PR linked, and nothing that a report could smuggle in.
  [ "$(grep -oE '(https?://|example/app#)[^ ,)]*' "$cm" | sort -u)" = "https://github.com/example/app/pull/7" ] || bad "$1: links something else than the PR"
  ! grep -q '@' "$cm" || bad "$1: comment has a mention"
  # Even with the state unchanged, the comment alone marks the PR as handled.
  for st in "$4" "$5"; do
    world "$2" "$3" "$pr" "$st" "$cm"; got=$(catch)
    case $got in nothing:*) ;; *) bad "$1: found again after the comment (state $st): $got" ;; esac
  done
}
at='"2026-01-09T08:00:00Z"'
c product-merged segoy:product "$at" promoted building "decision run"
c product-closed segoy:product null promoted needs-input "question run"
c report-final segoy:retro "$at" building "done" run
c report-ongoing segoy:retro "$at" building building run
c own-retro segoy:retro "$at" building building none
c report-broken segoy:retro "$at" building building run

has "$F/comment/product-closed.md" '"options": ["replan", "park", "reject"], "default": "park"'
has "$F/comment/report-broken.md" '"outcome": "failed"'
for f in product-merged product-closed report-final report-ongoing own-retro; do
  "$proto" "$F/pr/$f.md" > "$W/out" 2>&1 || bad "$f: the PR body should be valid"
done
"$proto" "$F/pr/report-broken.md" > "$W/out" 2>&1 && bad "report-broken: protocol.sh accepts the broken report"
has "$W/out" 'report: missing field: version'

[ "$fail" -eq 0 ] && echo "ok   segoy-gate-sync with an external builder ($n dry runs)"
exit "$fail"
