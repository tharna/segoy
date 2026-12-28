#!/bin/sh
# leak-check-commit.sh — PreToolUse hook: before a `git commit` in a single-repo
# session, run the project leak check on what the commit could contain.
#
# Exit 0 lets the command run, exit 2 blocks it with the reason on stderr. It fails
# closed: a crash, a timeout, a missing jq or a path it cannot follow all block.
# settings.json adds onFailure "block" for what this script cannot catch itself.
#
# Checked in each repo the command commits to: staged content (from the index),
# changed tracked files on disk (`commit -a`, `git add x && git commit`), and
# untracked files if the command also runs `git add`. Not seen: files the same
# command creates, aliases, and scripts that commit. CI covers those (ADR-017).
set -u
NAME='Segoy leak check blocked this commit'
block() { printf '%s: %s\n' "$NAME" "$1" >&2; exit 2; }

if [ "${1:-}" != --inner ]; then
  input=$(cat) || block "it could not read the hook input."
  # Cheap way out for nearly every Bash call; also needs no jq.
  case $input in *git*commit*) ;; *) exit 0 ;; esac
  limit=${SEGOY_LEAK_CHECK_SECONDS:-45}   # below the timeout in settings.json
  if command -v timeout >/dev/null 2>&1; then
    printf '%s' "$input" | timeout -k 2 "$limit" sh "$0" --inner
  else
    printf '%s' "$input" | sh "$0" --inner
  fi
  rc=$?
  case $rc in
    0|2) exit "$rc" ;;
    124|137) block "it did not finish within $limit seconds. Commit fewer files at a time." ;;
    *) block "it crashed (status $rc)." ;;
  esac
fi

here=$(cd "$(dirname "$0")" && pwd) || block "it could not find its own folder."
check=$here/../scripts/project-leak-check.sh
command -v jq >/dev/null 2>&1 || block "jq is not installed, so it cannot read the command. Install jq and commit again."
input=$(cat)
cmd=$(printf '%s' "$input" | jq -er '.tool_input.command | strings' 2>/dev/null) || block "it could not read the command from the hook input."
cwd=$(printf '%s' "$input" | jq -r '.cwd // ""' 2>/dev/null) || block "it could not read the hook input."
[ -n "$cwd" ] || cwd=$PWD

# Prints "add" if the command runs `git add`, and "commit <dir>" per `git commit`
# (dir "?" when it cannot be known). A small reader for shell words, not a full parser.
# shellcheck disable=SC2016  # $ belongs to awk
found=$(printf '%s\n' "$cmd" | CWD=$cwd awk '
  function heredoc(i,   r) {            # at "<<": remember the delimiter
    r = substr(s, i + 2, 80)
    if (substr(r, 1, 1) == "<") return i + 3
    if (match(r, /^-?[ \t]*["\047\\]?[A-Za-z0-9_.-]+/)) {
      r = substr(r, 1, RLENGTH); sub(/^-?[ \t]*["\047\\]?/, "", r); delim[++nd] = r
    }
    return i + 2
  }
  function bodies(i,   k, j, e, line) { # at a newline: skip the bodies of open here-documents
    i++
    for (k = 1; k <= nd; k++) {
      j = i
      while (j <= n) {
        e = index(substr(s, j), "\n"); e = e ? j + e - 1 : n + 1
        line = substr(s, j, e - j); sub(/^\t+/, "", line); j = e + 1
        if (line == delim[k]) { i = j; break }
      }
    }
    nd = 0
    return i
  }
  function squote(i,   e) { e = index(substr(s, i), "\047"); return e ? i + e : n + 2 }
  function ansi(i,   c) {               # after "$" and a single quote, where a backslash escapes
    while (i <= n) {
      c = substr(s, i, 1)
      if (c == "\\") i += 2
      else if (c == "\047") return i + 1
      else i++
    }
    return n + 2
  }
  function dquote(i,   c) {             # after the opening quote; returns the place after the closing one
    while (i <= n) {
      c = substr(s, i, 1)
      if (c == "\\") i += 2
      else if (c == "\"") return i + 1
      else if (substr(s, i, 2) == "$(") i = paren(i + 2)
      else i++
    }
    return n + 2
  }
  function paren(i,   c, depth) {       # after "$("; returns the place after the matching ")"
    depth = 1
    while (i <= n) {
      c = substr(s, i, 1)
      if (c == "\\") i += 2
      else if (substr(s, i, 2) == "$\047") i = ansi(i + 2)
      else if (c == "\047") i = squote(i + 1)
      else if (c == "\"") i = dquote(i + 1)
      else if (substr(s, i, 2) == "<<") i = heredoc(i)
      else if (c == "\n") i = bodies(i)
      else { if (c == "(") depth++; if (c == ")" && --depth == 0) return i + 1; i++ }
    }
    return n + 2
  }
  function endword() { if (inword) { w[++nw] = word; dyn[nw] = isdyn } word = ""; inword = isdyn = 0 }
  function join(base, k) {
    if (k > nw || dyn[k] || w[k] ~ /\n/) return "?"
    if (w[k] ~ /^\//) return w[k]
    return base == "?" ? "?" : base "/" w[k]
  }
  function endcmd(   k, j, dir, odd) {
    endword()
    odd = 0
    for (k = 1; k <= nw; k++) {
      if (w[k] ~ /^GIT_(DIR|WORK_TREE|INDEX_FILE)=/) odd = 1
      else if (w[k] !~ /^([A-Za-z_][A-Za-z0-9_]*=.*|then|do|else|elif|if|while|until|!|[{]|time|command|builtin)$/) break
    }
    if (w[k] == "cd" || w[k] == "pushd") {
      k++
      while (k <= nw && w[k] ~ /^-(-|[LPe]+)$/) k++
      cur = (w[k] == "-") ? "?" : join(cur, k)
    } else for (; k <= nw; k++) {
      if (w[k] !~ /^(.*\/)?git$/) continue
      dir = cur
      for (j = k + 1; j <= nw && w[j] ~ /^-/; j++) {
        if (w[j] == "-C") dir = join(dir, ++j)
        else if (w[j] ~ /^--(git-dir|work-tree)/) { odd = 1; if (w[j] !~ /=/) j++ }
        else if (w[j] ~ /^(-c|--namespace|--config-env|--attr-source|--super-prefix)$/) j++
      }
      if (j > nw) continue
      if (w[j] == "add" || w[j] == "stage") print "add"
      if (w[j] == "commit") print "commit " (odd ? "?" : dir)
    }
    for (k in w) delete w[k]
    for (k in dyn) delete dyn[k]
    nw = 0
  }
  { s = s $0 "\n" }
  END {
    n = length(s); cur = ENVIRON["CWD"]; i = 1
    while (i <= n) {
      c = substr(s, i, 1)
      if (c == "\\") {
        if (substr(s, i + 1, 1) != "\n") { word = word substr(s, i + 1, 1); inword = 1 }
        i += 2
      } else if (substr(s, i, 2) == "$\047") { i = ansi(i + 2); inword = isdyn = 1 }
      else if (c == "\047") {
        e = squote(i + 1); word = word substr(s, i + 1, e - i - 2); inword = 1; i = e
      } else if (c == "\"") {
        e = dquote(i + 1); t = substr(s, i + 1, e - i - 2); inword = 1; i = e
        if (t ~ /[$`]/) isdyn = 1
        word = word t
      } else if (substr(s, i, 2) == "$(") { i = paren(i + 2); inword = isdyn = 1 }
      else if (c == "`") { e = index(substr(s, i + 1), "`"); i = e ? i + e + 1 : n + 1; inword = isdyn = 1 }
      else if (substr(s, i, 2) == "<<") { endword(); i = heredoc(i) }
      else if (c == "\n") { endcmd(); i = bodies(i) }
      else if (c == "#" && !inword) { while (i <= n && substr(s, i, 1) != "\n") i++ }
      else if (c == " " || c == "\t") { endword(); i++ }
      else if (c == "(") { endcmd(); stack[++sp] = cur; i++ }
      else if (c == ")") { endcmd(); if (sp) cur = stack[sp--]; i++ }
      else if (c ~ /[;&|]/) { endcmd(); i++ }
      else { if (c ~ /[$*?~]/ || c == "[") isdyn = 1; word = word c; inword = 1; i++ }
    }
    endcmd()
  }') || block "it could not read the command."

strict=1
dirs=$(printf '%s\n' "$found" | sed -n 's/^commit //p' | sort -u)
if [ -z "$dirs" ]; then
  # Perhaps inside a string or here-document that a shell will run: check where we are.
  printf '%s\n' "$cmd" | grep -qE 'git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+commit([^-[:alnum:]_]|$)' || exit 0
  dirs=$cwd strict=0
fi
adds=0
case "
$found
" in *"
add
"*) adds=1 ;; esac

tmp=$(mktemp -d) || block "it could not make a temporary folder."
trap 'rm -rf "$tmp"' EXIT

# scan LIST WHERE — check the NUL-separated files in LIST, relative to the current folder.
scan() {
  # Folders are submodules. Links on disk are skipped; staged links are plain files here.
  # shellcheck disable=SC2016  # expanded by the inner shell
  xargs -0 sh -c 'for f; do if [ -L "$f" ] || [ -d "$f" ]; then continue; fi; printf "%s\0" "$f"; done' sh \
    < "$1" > "$tmp/files" || block "it could not list the $2."
  [ -s "$tmp/files" ] || return 0
  xargs -0 sh "$check" --config "$root/.segoy/config.yml" < "$tmp/files" > "$tmp/out" 2>&1 && return 0
  if grep -q '^LEAK ' "$tmp/out"; then why="private content in the $2 of $root:"
  else why="it could not check the $2 of $root:"; fi
  block "$why
$(cat "$tmp/out")"
}

# check_repo DIR
check_repo() {
  [ "$1" != '?' ] || block "it cannot tell which repo this commits to. Use a literal path in cd or git -C, without variables, --git-dir or GIT_DIR."
  root=$(cd "$1" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null) || root=
  if [ -z "$root" ]; then
    [ "$strict" -eq 1 ] || return 0
    block "$1 is not a git work tree yet. Create it first, then commit in a separate command."
  fi
  cd "$root" || block "it could not open $root."

  git diff --cached --name-only -z --no-relative --no-renames --ignore-submodules=all --diff-filter=AMT > "$tmp/staged" \
    || block "it could not list the staged files of $root."
  { git diff --name-only -z --no-relative --no-renames --ignore-submodules=all --diff-filter=AMTU \
      && { [ "$adds" -eq 0 ] || git ls-files -z --others --exclude-standard; }; } > "$tmp/disk" \
    || block "it could not list the changed files of $root."

  scan "$tmp/disk" "changed files on disk"
  rm -rf "$tmp/index"; mkdir "$tmp/index" || block "it could not make a temporary folder."
  git -c core.symlinks=false checkout-index -z --stdin --prefix="$tmp/index/" < "$tmp/staged" \
    || block "it could not read the staged files of $root."
  cd "$tmp/index" || block "it could not open its temporary folder."
  scan "$tmp/staged" "staged files"
}

while IFS= read -r d; do
  check_repo "$d"
done <<EOT
$dirs
EOT
exit 0
