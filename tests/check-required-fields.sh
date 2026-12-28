#!/bin/sh
# check-required-fields.sh — take each valid `product` and `report` block, remove one
# field at a time, and expect protocol.sh to refuse it by name (#54). Run from the repo root.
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

[ "$fail" -eq 0 ] && echo "ok: product and report refuse each missing field"
exit "$fail"
