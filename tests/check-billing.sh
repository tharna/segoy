#!/bin/sh
# check-billing.sh — runs stay on the subscription (ADR-027): `segoy doctor` fails on API key
# settings, and every task prompt starts with the preflight line. Run from the repo root.
set -u
S=scripts/segoy
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
fail=0
ok()  { echo "pass  $1"; }
bad() { echo "FAIL  $1"; fail=1; }

# Assembled at run time so this file itself passes the leak check.
val=planted-value-1234567890
key="sk-ant-""api03-$val"
oat="sk-ant-""oat01-$val"
okline="ok   no API key settings"

# plant FILE LINE NAME CONTENT — doctor on a repo with only FILE must fail and name FILE:LINE: NAME.
n=0
plant() {
  n=$((n + 1)); r=$T/r$n
  mkdir -p "$r/$(dirname "$1")"
  printf '%s\n' "$4" > "$r/$1"
  $S doctor --offline "$r" > "$T/out" 2>&1; st=$?
  if [ "$st" -eq 1 ] && grep -qF "FAIL $1:$2: $3 can bill outside the subscription (ADR-027); remove it" "$T/out"; then
    ok "$1: $3 found"
  else
    bad "$1: $3 found (exit $st)"; cat "$T/out"
  fi
  if grep -qF "$val" "$T/out"; then bad "$1: $3 value never printed"; else ok "$1: $3 value never printed"; fi
  if grep -qF "$okline" "$T/out"; then bad "$1: $3 not also reported clean"; fi
}

for f in .claude/settings.json .claude/settings.local.json; do
  plant $f 2 apiKeyHelper "{
  \"apiKeyHelper\": \"echo $val\"
}"
  for v in ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN; do
    plant $f 2 $v "{ \"env\": {
  \"$v\": \"$val\"
} }"
  done
  plant $f 1 "Anthropic API key" "{ \"env\": { \"OTHER\": \"$key\" } }"
done
for f in .github/workflows/a.yml .github/workflows/b.yaml; do
  for v in ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN; do
    plant $f 3 $v "# comment
env:
  $v: $val"
  done
  plant $f 2 apiKeyHelper "with:
  settings: '{\"apiKeyHelper\": \"$val\"}'"
  plant $f 2 ANTHROPIC_API_KEY "with:
  anthropic_api_key: \${{ secrets.X }} # $val"
  plant $f 1 "Anthropic API key" "run: echo $key"
done

# clean DESC DIR — doctor must pass and report no billing finding.
clean() {
  if $S doctor --offline "$2" > "$T/out" 2>&1 && grep -qF "$okline" "$T/out" && ! grep -qF ADR-027 "$T/out"; then
    ok "$1"
  else
    bad "$1"; cat "$T/out"
  fi
}
git init -q "$T/brain"
$S init brain --no-github "$T/brain" > /dev/null 2>&1
sed -i -e 's/^owner: .*/owner: example/' -e 's#^brain_repo: .*#brain_repo: example/brain#' \
       -e 's#^tool_repo: .*#tool_repo: example/segoy#' -e 's/^capture_language: .*/capture_language: en/' "$T/brain/.segoy/config.yml"
clean "clean brain passes" "$T/brain"
# The plants above also lack a config; here the key is the only thing wrong.
printf '{ "apiKeyHelper": "%s" }\n' "$val" > "$T/brain/.claude/settings.local.json"
$S doctor --offline "$T/brain" > "$T/out" 2>&1; st=$?
if [ "$st" -eq 1 ] && [ "$(grep -c '^FAIL' "$T/out")" -eq 1 ]; then
  ok "a key setting alone fails an otherwise clean brain"
else
  bad "a key setting alone fails an otherwise clean brain (exit $st)"; cat "$T/out"
fi
git init -q "$T/project"
$S init project --no-github --repo example/app "$T/project" > /dev/null 2>&1
sed -i -e 's/^owner: .*/owner: example/' "$T/project/.segoy/config.yml"
clean "clean project passes" "$T/project"
rm -rf "$T/project/.github/workflows"
clean "repo without workflows passes" "$T/project"
mkdir -p "$T/project/.github/workflows"
cat > "$T/project/.github/workflows/claude.yml" <<EOF
with:
  # anthropic_api_key: not used
  claude_code_oauth_token: \${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
  other: $oat
EOF
clean "commented line and subscription token pass" "$T/project"

# shellcheck disable=SC2016  # literal backticks
pre='Preflight: if `ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN` is set, stop and say which one. Print the name, never the value.'
for f in tasks/*.md; do
  [ "$f" = tasks/README.md ] && continue
  first=$(awk '/^## Prompt/ { p = 1; next } p && /^```/ { getline; print; exit }' "$f")
  if [ "$first" = "$pre" ]; then ok "$f: prompt starts with the preflight line"; else bad "$f: prompt starts with the preflight line"; fi
done
exit "$fail"
