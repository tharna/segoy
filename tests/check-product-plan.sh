#!/bin/sh
# check-product-plan.sh — the form of product.md (#54): the template has the fixed
# frontmatter and sections, and a filled-in plan keeps them, loses its private part
# on promotion and agrees with its `product` block. Run from the repo root.
set -u
TPL=kit/brain/.claude/skills/segoy-product/template.md
FX=tests/fixtures/product
SCRIPTS=kit/common/.claude/scripts
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
fail=0
bad() { echo "FAIL $*"; fail=1; }

cat > "$T/sections" <<'EOF'
## Why
## Who it is for
## What
## Limits
## Order
## What was found out
## Open questions
## Assumptions
EOF
printf '%s\n' id title kind state visibility created updated source links > "$T/keys"

# check_form NAME FILE — frontmatter keys and sections, complete and in order.
check_form() {
  awk 'NR == 1 { next } $0 == "---" { exit } { sub(/:.*/, ""); print }' "$2" | cmp -s - "$T/keys" || bad "$1: frontmatter keys differ"
  grep -qx 'kind: product' "$2" || bad "$1: kind is not product"
  grep '^## ' "$2" | cmp -s - "$T/sections" || bad "$1: sections differ from the fixed eight"
}
# items FILE SECTION PATTERN — number of lines in SECTION that match PATTERN.
items() { awk -v s="## $2" -v p="$3" '/^## / { on = ($0 == s); next } on && $0 ~ p && $0 != "- None." { n++ } END { print n + 0 }' "$1"; }

# shellcheck disable=SC2016  # backticks are Markdown
awk '$0 == "```markdown" { b = 1; next } $0 == "```" { b = 0 } b' "$TPL" > "$T/template.md"
check_form template "$T/template.md"
[ "$(items "$T/template.md" What '^[0-9]+\. ')" -ge 1 ] || bad "template: What is not numbered"
"$SCRIPTS/strip-private.sh" "$T/template.md" > /dev/null 2>&1 || bad "template: private markers unbalanced"

check_form fixture "$FX/product.md"
"$SCRIPTS/strip-private.sh" "$FX/product.md" > "$T/promoted.md" 2> "$T/removed" || bad "fixture: strip-private fails"
check_form "promoted fixture" "$T/promoted.md"
! grep -qE 'self/|private -->' "$T/promoted.md" || bad "promoted fixture still holds private text"
"$SCRIPTS/leak-guard.sh" "$T/promoted.md" > /dev/null 2>&1 || bad "promoted fixture fails the leak check"

"$SCRIPTS/protocol.sh" "$FX/pr-body.md" > /dev/null || bad "fixture: product block is refused"
# shellcheck disable=SC2016  # backticks are Markdown
awk '$0 == "```segoy" { b = 1; next } $0 == "```" { b = 0 } b' "$FX/pr-body.md" > "$T/block"
want="$(items "$T/promoted.md" What '^[0-9]+\. ') $(items "$T/promoted.md" 'Open questions' '^- ') $(items "$T/promoted.md" Assumptions '^- ') $(sed -n 's/^.*removed \([0-9]*\) private.*/\1/p' "$T/removed")"
have=$(jq -r '"\(.points) \(.open_questions) \(.assumptions | length) \(.omitted_private)"' "$T/block")
[ "$have" = "$want" ] || bad "fixture: block counts '$have', file has '$want'"

[ "$fail" -eq 0 ] && echo "ok: product plan form"
exit "$fail"
