#!/bin/sh
# check-commit-hook.sh — the commit leak check fails closed (#58). Run from the repo root.
# Whether Claude Code honours onFailure cannot be tested here; see S6 in docs/adr/spikes-2026-11.md.
set -u
KIT=$PWD/kit
T=$(mktemp -d) || exit 2
T=$(cd "$T" && pwd -P)
trap 'rm -rf "$T"' EXIT
fail=0
ok()  { echo "pass  $1"; }
bad() { echo "FAIL  $1"; [ ! -s "$T/out" ] || sed 's/^/        /' "$T/out"; fail=1; }
mail="owner""@""realmail"".fi"   # assembled so this file passes the leak check

new_repo() {
  git init -q "$1"
  git -C "$1" config user.email noreply@example.com
  git -C "$1" config user.name test
  git -C "$1" config commit.gpgsign false
  seq 1 40 > "$1/base.md"
  git -C "$1" add base.md && git -C "$1" commit -qm base
}
new_repo "$T/p"; new_repo "$T/other repo"
mkdir "$T/p/.claude" "$T/p/sub" "$T/plain"
cp -R "$KIT/common/.claude/scripts" "$KIT/project/.claude/hooks" "$T/p/.claude/"
cp "$KIT"/project/.claude/scripts/* "$T/p/.claude/scripts/"
printf '.claude/\n' > "$T/p/.git/info/exclude"
HOOK=$T/p/.claude/hooks/leak-check-commit.sh
SCRIPTS=$T/p/.claude/scripts
cwd=$T/p

run() { jq -n --arg c "$1" --arg d "$cwd" '{cwd: $d, tool_input: {command: $c}}' | sh "$HOOK" > "$T/out" 2>&1; }
# blocks NAME COMMAND TEXT — exit 2, says what it is, and gives the reason TEXT.
blocked() {
  if [ "$2" -eq 2 ] && grep -qF "Segoy leak check blocked this commit" "$T/out" && grep -qF -- "$3" "$T/out"; then
    ok "blocks: $1"; else bad "blocks: $1 (exit $2)"; fi
}
blocks() { run "$2"; blocked "$1" $? "$3"; }
allows() { run "$2"; rc=$?; if [ "$rc" -eq 0 ]; then ok "allows: $1"; else bad "allows: $1 (exit $rc)"; fi; }
clean() { git -C "$T/p" reset -q --hard; git -C "$T/p" clean -qfd; mkdir -p "$T/p/sub"; }
leak() { printf 'reach me at %s\n' "$mail" >> "$1"; }

# --- the check itself fails
printf 'clean\n' > "$T/p/ok.md"; git -C "$T/p" add ok.md
allows "a clean commit" "git commit -m x"
mv "$SCRIPTS/leak-guard.sh" "$T/guard"
printf '#!/bin/sh\nkill -9 $$\n' > "$SCRIPTS/leak-guard.sh"
blocks "guard crashes" "git commit -m x" "it could not check"
printf '#!/bin/sh\nsleep 20\n' > "$SCRIPTS/leak-guard.sh"
if command -v timeout >/dev/null 2>&1; then
  export SEGOY_LEAK_CHECK_SECONDS=1
  blocks "guard takes too long" "git commit -m x" "did not finish within 1 seconds"
  unset SEGOY_LEAK_CHECK_SECONDS
fi
rm "$SCRIPTS/leak-guard.sh"
blocks "guard is missing" "git commit -m x" "it could not check"
mv "$T/guard" "$SCRIPTS/leak-guard.sh"
mkdir "$T/nojq"
for c in sh cat dirname git timeout; do
  if p=$(command -v "$c"); then ln -s "$p" "$T/nojq/$c"; fi
done
printf '{"tool_input":{"command":"git commit -m x"}}' | PATH=$T/nojq sh "$HOOK" > "$T/out" 2>&1
blocked "jq is missing" $? "jq is not installed"
printf '{"tool_input":{"command":"ls"}}' | PATH=$T/nojq sh "$HOOK" > "$T/out" 2>&1; rc=$?
if [ "$rc" -eq 0 ]; then ok "allows: other commands without jq"; else bad "allows: other commands without jq"; fi
printf 'not json: git commit' | sh "$HOOK" > "$T/out" 2>&1
blocked "input is not JSON" $? "could not read the command"
chmod -x "$HOOK"
allows "hook without its exec bit" "git commit -m x"

# --- file names
clean
printf 'clean\n' | tee "$T/p/a b.md" "$T/p/ä.md" "$T/p/-dash.md" > "$T/p/it's.md"
ln -s nowhere "$T/p/link"
git -C "$T/p" add -A
allows "clean files with spaces, quotes, dashes, non-ASCII; a dangling link" "git commit -m x"
clean; leak "$T/p/a b.md"; git -C "$T/p" add -A
blocks "leak in a file name with spaces" "git commit -m x" "LEAK a b.md:1"
if grep -qF "$mail" "$T/out"; then bad "message never shows the leaked text"; else ok "message never shows the leaked text"; fi

# --- ways to write a commit, with a staged leak
for c in "git -C . commit -m x" "git -c a.b=c commit -m x" "git --no-pager commit" "/usr/bin/git commit" \
         "A=1 git commit -m x" "cd sub && git commit -m x" "git -C '$T/p' commit" "true; (cd sub; git commit)" \
         "sh -c 'git commit -m x'" "if true; then git commit; fi" "echo 'a' # it's
git commit -m x" "cat > /dev/null <<'EOF'
it's \"
EOF
git commit -m x" "git commit -m \"\$(cat <<'EOF'
it's a \"message\" :)
EOF
)\""; do
  blocks "$c" "$c" "LEAK a b.md:1"
done
for c in "ls" "git status" "git log --grep commit" "git commit-tree x" "echo commit; git status"; do allows "$c" "$c"; done
cwd=$T/other\ repo
blocks "git -C to the repo, from elsewhere" "git -C ../p commit -m x" "LEAK a b.md:1"
allows "clean commit elsewhere" "git commit -m x"
cwd=$T/p; clean
leak "$T/other repo/o.md"; git -C "$T/other repo" add o.md
blocks "git -C to another repo" "git -C '../other repo' commit -m x" "LEAK o.md:1"
blocks "message with quotes, then a second repo" "git commit -m \"\$(cat <<'EOF'
it's \"x\"
EOF
)\" && cd '../other repo' && git commit -m y" "LEAK o.md:1"
# shellcheck disable=SC2016  # literal shell text
blocks "\$'...' quoting, then another repo" "echo \$'it\\'s' && cd '../other repo' && git commit -m x" "LEAK o.md:1"
allows "subshell cd does not leak out" "(cd '../other repo'); git commit -m x"
# shellcheck disable=SC2016  # the hook must see the variable
for c in 'git -C "$DIR" commit -m x' 'cd $DIR && git commit' 'git -C $(pwd) commit' 'GIT_DIR=/x git commit' 'git --git-dir=/x commit'; do
  blocks "$c" "$c" "cannot tell which repo"
done
blocks "folder that is no repo" "cd ../plain && git commit" "not a git work tree"

# --- content that is not staged, or not on disk
leak "$T/p/base.md"
blocks "git commit -a" "git commit -am x" "LEAK base.md:41"
blocks "git add x && git commit" "git add base.md && git commit -m x" "changed files on disk"
git -C "$T/p" add base.md; seq 1 40 > "$T/p/base.md"
blocks "staged leak, cleaned on disk" "git commit -m x" "staged files"
clean; git -C "$T/p" mv base.md moved.md; leak "$T/p/moved.md"; git -C "$T/p" add moved.md
blocks "renamed file" "git commit -m x" "LEAK moved.md:41"
clean; leak "$T/p/new.md"
blocks "untracked file with git add" "git add -A && git commit -m x" "LEAK new.md:1"
allows "untracked file without git add" "git commit -m x"
clean; git -C "$T/p" rm -q base.md
allows "deleting a file" "git commit -m x"
clean
git -C "$T/p" update-index --add --cacheinfo "160000,$(git -C "$T/other repo" rev-parse HEAD),mod"
allows "a submodule" "git commit -m x"

# --- repo states
clean; git -C "$T/p" worktree add -q "$T/wt" -b wt; leak "$T/wt/w.md"; git -C "$T/wt" add w.md
blocks "linked worktree" "git -C ../wt commit -m x" "LEAK w.md:1"
allows "clean repo while its worktree has a leak" "git commit -m x"
clean; leak "$T/p/ita.md"; git -C "$T/p" add -N ita.md
blocks "git add -N, then commit -a" "git commit -am x" "LEAK ita.md:1"
clean; git -C "$T/p" config diff.relative true; leak "$T/p/top.md"; git -C "$T/p" add top.md
cwd=$T/p/sub
blocks "diff.relative, from a subfolder" "git commit -m x" "LEAK top.md:1"
cwd=$T/p; git -C "$T/p" config --unset diff.relative
git init -q "$T/first"; leak "$T/first/a.md"; git -C "$T/first" add a.md
blocks "first commit of a repo" "git -C ../first commit -m x" "LEAK a.md:1"
clean; git -C "$T/p" checkout -q -b side; echo side > "$T/p/base.md"; git -C "$T/p" commit -qam side
git -C "$T/p" checkout -q -b mine HEAD~1; echo mine > "$T/p/base.md"; git -C "$T/p" commit -qam mine
git -C "$T/p" merge -q side >/dev/null 2>&1; echo both > "$T/p/base.md"
allows "concluding a merge" "git add base.md && git commit -m x"
leak "$T/p/base.md"
blocks "concluding a merge with a leak" "git add base.md && git commit -m x" "LEAK base.md:2"
git -C "$T/p" merge --abort

# --- without timeout (macOS), the check still runs
clean; leak "$T/p/new.md"; git -C "$T/p" add new.md
mkdir "$T/notimeout"
for c in sh cat dirname git jq awk sed sort grep mktemp rm mkdir xargs cut; do ln -s "$(command -v "$c")" "$T/notimeout/$c"; done
jq -n --arg d "$cwd" '{cwd: $d, tool_input: {command: "git commit -m x"}}' | PATH=$T/notimeout sh "$HOOK" > "$T/out" 2>&1
blocked "no timeout command" $? "LEAK new.md:1"

# --- settings: what the script cannot catch itself
: > "$T/out"
if jq -e '[.hooks.PreToolUse[].hooks[] | select(.command | test("leak-check-commit"))]
     | length == 1 and all(.onFailure == "block" and .timeout == 60 and (.command | startswith("sh ")))' \
     "$KIT/project/.claude/settings.json" >/dev/null; then ok "settings: onFailure block, timeout 60, run by sh"
else bad "settings: onFailure block, timeout 60, run by sh"; fi
exit $fail
