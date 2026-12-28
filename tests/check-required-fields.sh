#!/bin/sh
# check-required-fields.sh — take each valid `product` and `report` block, remove or break
# one field at a time, and expect protocol.sh to refuse it by name (#54). Run from the repo root.
set -u
proto=kit/common/.claude/scripts/protocol.sh
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
fail=0
bad() { echo "FAIL $*"; fail=1; }

# wrap — the JSON on stdin as a `segoy` block.
# shellcheck disable=SC2016  # backticks are Markdown
wrap() { printf '```segoy\n'; cat; printf '```\n'; }

# check_kind KIND FIELD... — the valid block has exactly these fields, and needs every one.
check_kind() {
  kind=$1; shift
  # shellcheck disable=SC2016  # backticks are Markdown
  awk '/^````/ { o = !o; next } o { next } $0 == "```segoy" { b = 1; next } $0 == "```" { b = 0; next } b' \
    tests/fixtures/protocol/valid.md | jq -c --arg k "$kind" 'select(.kind == $k)' > "$T/block"
  [ "$(wc -l < "$T/block")" -eq 1 ] || { bad "$kind: want one block in valid.md"; return; }
  wrap < "$T/block" | "$proto" - > /dev/null || bad "$kind: the complete block is refused"
  want=$(printf '%s\n' kind v "$@" | sort | tr '\n' ' ')
  have=$(jq -r 'keys[]' "$T/block" | sort | tr '\n' ' ')
  [ "$have" = "$want" ] || bad "$kind: fields are '$have', expected '$want'"
  for f in v "$@"; do
    if jq -c --arg f "$f" 'del(.[$f])' "$T/block" | wrap | "$proto" - > "$T/out" 2>&1; then
      bad "$kind without $f is accepted"
    fi
    grep -qF "$kind: missing field: $f" "$T/out" || bad "$kind without $f: field not named"
  done
}

check_kind product idea name summary points open_questions assumptions omitted_private checks
check_kind report idea finished version final proposals

# check_values KIND — one jq edit per line on stdin, "<field> <edit>": each must be refused for that field.
check_values() {
  awk '/^````/ { o = !o; next } o { next } $0 == "```segoy" { b = 1; next } $0 == "```" { b = 0; next } b' \
    tests/fixtures/protocol/valid.md | jq -c --arg k "$1" 'select(.kind == $k)' > "$T/block"
  while read -r f edit; do
    if jq -c "$edit" "$T/block" | wrap | "$proto" - > "$T/out" 2>&1; then bad "$1 accepts $edit"; fi
    grep -qF "bad field $f:" "$T/out" || bad "$1 with $edit: $f not named"
    [ "$(grep -c '^FAIL' "$T/out")" -eq 1 ] || bad "$1 with $edit: want exactly one error"
  done
}
check_values product <<'EOF'
idea .idea = "I-1"
name .name = ""
summary .summary = 3
points .points = 0
points .points = 1.5
points .points = "5"
open_questions .open_questions = -1
assumptions .assumptions = null
text .assumptions[0].text = ""
confidence .assumptions[0].confidence = "sure"
source .assumptions[0].source = "ways/x.md"
omitted_private .omitted_private = null
checks .checks = {"leak-check": "fail"}
EOF
check_values report <<'EOF'
idea .idea = "I-1"
finished .finished = []
finished .finished = "all"
finished .finished = [1]
version .version = 2
final .final = "true"
final .final = null
proposals .proposals = null
proposals .proposals = [""]
EOF
# Both values of `final`, empty lists that may be empty, and unknown fields are fine.
for edit in '.final = true' '.final = false' '.proposals = []' '.extra = 1'; do
  jq -c "$edit" "$T/block" | wrap | "$proto" - > /dev/null 2>&1 || bad "report refuses $edit"
done

[ "$fail" -eq 0 ] && echo "ok: product and report refuse each missing field and bad value"
exit "$fail"
