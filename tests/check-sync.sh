#!/bin/sh
# check-sync.sh — offline tests for `segoy sync` (T4.1). Run from the repo root.
# Works on a copy of Segoy so the kit can be changed between syncs.
set -u
T=$(mktemp -d) || exit 2
trap 'rm -rf "$T"' EXIT
fail=0
ok()  { echo "pass  $1"; }
bad() { echo "FAIL  $1"; fail=1; }
t()   { d=$1; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi; }
tn()  { d=$1; shift; if "$@" >/dev/null 2>&1; then bad "$d"; else ok "$d"; fi; }
# shellcheck disable=SC2329  # used through t/tn
has() { grep -qF -- "$2" "$1"; }

mkdir -p "$T/segoy"
cp -R scripts kit migrations VERSION "$T/segoy/"
S=$T/segoy/scripts/segoy
K=$T/segoy/kit
P=$T/p
B=$T/b
git init -q "$P"
git init -q "$B"
"$S" init project --no-github "$P" >/dev/null 2>&1 || bad "init project"
"$S" init brain --no-github "$B" >/dev/null 2>&1 || bad "init brain"

# Fresh repos are up to date.
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "fresh project: sync succeeds" test $? -eq 0
t  "fresh project: up to date" has "$T/out" "up to date"

# 1. Kit file changed, target untouched -> updated.
printf '\n- extra rule\n' >> "$K/project/.claude/skills/segoy-retro/SKILL.md"
"$S" sync --dry-run --no-github "$P" > "$T/out" 2>&1
t  "dry run reports the update" has "$T/out" "update    .claude/skills/segoy-retro/SKILL.md"
tn "dry run writes nothing" has "$P/.claude/skills/segoy-retro/SKILL.md" "extra rule"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "update applied" has "$P/.claude/skills/segoy-retro/SKILL.md" "extra rule"
t  "manifest records the new hash" sh -c "[ \"\$(jq -r '.files[\".claude/skills/segoy-retro/SKILL.md\"]' '$P/.segoy/manifest.json')\" = \"\$(git hash-object '$P/.claude/skills/segoy-retro/SKILL.md')\" ]"
t  "version file written" test -s "$P/.segoy/version"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "second run: up to date (idempotent)" has "$T/out" "up to date"

# 1b. Target holds an older committed kit version, manifest hash stale -> update, not conflict.
git -C "$T/segoy" init -q && git -C "$T/segoy" add -A && git -C "$T/segoy" -c user.name=t -c user.email=t@example.invalid commit -qm v1  # leak-guard: allow (test identity)
cp "$K/project/.claude/agents/implementer.md" "$P/.claude/agents/implementer.md"
jq '.files[".claude/agents/implementer.md"] = "0000000000000000000000000000000000000000"' "$P/.segoy/manifest.json" > "$T/m" && cat "$T/m" > "$P/.segoy/manifest.json"
printf '\n- newer kit line\n' >> "$K/project/.claude/agents/implementer.md"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "old kit version with stale manifest: updated" has "$T/out" "update    .claude/agents/implementer.md"
t  "old kit version replaced" has "$P/.claude/agents/implementer.md" "newer kit line"

# 2. Target changed a managed file, kit changed it too -> conflict, local kept.
printf '{"local": true}\n' > "$P/.claude/settings.json"
printf '{"kit": 2}\n' > "$K/project/.claude/settings.json"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "conflict reported" has "$T/out" "conflict  .claude/settings.json"
t  "local change kept" has "$P/.claude/settings.json" '"local"'
t  "new version written beside it" has "$P/.claude/settings.json.segoy-new" '"kit": 2'
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "unresolved conflict shown as pending" has "$T/out" "pending   .claude/settings.json"

# 3. New kit file -> added with its mode.
printf '#!/bin/sh\necho hi\n' > "$K/common/.claude/scripts/new-tool.sh"; chmod +x "$K/common/.claude/scripts/new-tool.sh"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "new file added" has "$T/out" "add       .claude/scripts/new-tool.sh"
t  "new script executable" test -x "$P/.claude/scripts/new-tool.sh"

# 4. Kit file removed -> orphan reported, never deleted.
rm "$K/common/.claude/scripts/new-tool.sh"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "orphan reported" has "$T/out" "orphan    .claude/scripts/new-tool.sh"
t  "orphan kept" test -f "$P/.claude/scripts/new-tool.sh"

# 5. Managed file deleted in the target -> restored.
rm "$P/.claude/agents/verifier.md"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "deleted managed file restored" has "$T/out" "restore   .claude/agents/verifier.md"
t  "restored file present" test -f "$P/.claude/agents/verifier.md"

# 6. Repo-owned files are never touched.
cp "$P/CLAUDE.md" "$T/claude.before"; cp "$P/.segoy/config.yml" "$T/config.before"
printf '\nkit change\n' >> "$K/project/CLAUDE.md.tmpl"
printf '\nnew_key: x\n' >> "$K/project/.segoy/config.yml.tmpl"
printf 'kit text\n' > "$K/project/docs/specs/.gitkeep"
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "project CLAUDE.md untouched" cmp -s "$P/CLAUDE.md" "$T/claude.before"
t  "config untouched" cmp -s "$P/.segoy/config.yml" "$T/config.before"
tn "unmanaged kit file not updated" has "$P/docs/specs/.gitkeep" "kit text"

# 7. Brain: CLAUDE.md is managed there; a skeleton file the owner removed stays removed.
rm "$B/journal/.gitkeep"
printf '\n12. extra rule\n' >> "$K/brain/CLAUDE.md"
"$S" sync --no-github "$B" > "$T/out" 2>&1
t  "brain CLAUDE.md updated" has "$B/CLAUDE.md" "12. extra rule"
tn "removed skeleton file not restored" test -e "$B/journal/.gitkeep"
tn "brain gets no project files" test -e "$B/.claude/skills/segoy-implement/SKILL.md"

# 8a. Version and migrations.
printf -- '---\nversion: 9.9.9\n---\n' > "$T/segoy/migrations/9.9.9.md"
printf '0.0.9+abc\n' > "$P/.segoy/version"
"$S" sync --dry-run --no-github "$P" > "$T/out" 2>&1
t  "older version: version line" has "$T/out" "version   0.0.9 -> $(cat "$T/segoy/VERSION")"
t  "older version: migration listed" has "$T/out" "migrate   migrations/$(cat "$T/segoy/VERSION").md"
tn "future migration not listed" has "$T/out" "migrations/9.9.9.md"
tn "README is not a migration" has "$T/out" "migrations/README.md"
"$S" sync --no-github "$P" > /dev/null 2>&1
"$S" sync --no-github "$P" > "$T/out" 2>&1
t  "after sync: no migration listed" sh -c "! grep -q migrate '$T/out'"
t  "after sync: up to date" has "$T/out" "up to date"

# 8b. A 0.1.0 project from before the builder setting (#54): label and note arrive, config stays.
N=$T/n
git init -q "$N"
"$S" init project --no-github "$N" >/dev/null 2>&1 || bad "init project (0.1.0)"
jq 'del(.labels[] | select(.name == "segoy:product"))' "$N/.segoy/labels.json" > "$T/l" && cat "$T/l" > "$N/.segoy/labels.json"
grep -v builder "$N/.segoy/config.yml" > "$T/c" && cat "$T/c" > "$N/.segoy/config.yml"
jq --arg h "$(git hash-object --no-filters "$N/.segoy/labels.json")" '.files[".segoy/labels.json"] = $h' "$N/.segoy/manifest.json" > "$T/m" && cat "$T/m" > "$N/.segoy/manifest.json"
printf '0.1.0+abc\n' > "$N/.segoy/version"
cp "$N/.segoy/config.yml" "$T/config.before"
"$S" sync --no-github "$N" > "$T/out" 2>&1
t  "0.1.0 project: label added" jq -e 'any(.labels[]; .name == "segoy:product")' "$N/.segoy/labels.json"
t  "0.1.0 project: 0.2.0 note listed" has "$T/out" "migrate   migrations/0.2.0.md"
tn "0.1.0 project: 0.1.0 note not listed" has "$T/out" "migrations/0.1.0.md"
t  "0.1.0 project: config byte-identical" cmp -s "$N/.segoy/config.yml" "$T/config.before"
"$S" sync --no-github "$N" > "$T/out" 2>&1
t  "0.1.0 project: second sync up to date" has "$T/out" "up to date"

# 8c. The same with GitHub: sync creates the missing label and updates those that exist.
mkdir "$T/bin"
cat > "$T/bin/gh" <<'EOF'
#!/bin/sh
# Fake gh: only segoy:product is new; every other label exists already.
printf '%s\n' "$*" >> "$FAKE_LOG"
case "$*" in
  *"-X POST"*"name=segoy:product "*|*"-X PATCH"*) echo '{}' ;;
  *) echo '{"errors":[{"code":"already_exists"}]}'; exit 1 ;;
esac
EOF
chmod +x "$T/bin/gh"
git -C "$N" remote add origin https://github.com/example/app.git
printf '0.1.0+abc\n' > "$N/.segoy/version"
FAKE_LOG=$T/gh.log PATH="$T/bin:$PATH" "$S" sync "$N" > "$T/out" 2>&1
t  "sync with GitHub succeeds" test $? -eq 0
t  "sync creates segoy:product on GitHub" has "$T/gh.log" "-X POST repos/example/app/labels -f name=segoy:product -f color=ff9a3c"
tn "sync does not patch the new label" has "$T/gh.log" "labels/segoy%3Aproduct"
t  "sync updates an existing label" has "$T/gh.log" "-X PATCH repos/example/app/labels/segoy%3Aplan"
t  "sync reports no failed label" has "$T/out" ", 0 failed"

# 8. Usage errors.
# shellcheck disable=SC2016  # backticks are Markdown
printf 'note\n\n```segoy\n{"type": "run", "skill": "segoy-sync"}\n```\n' > "$T/bad-footer.md"
cp "$P/.segoy/manifest.json" "$T/m.before"
tn "invalid --pr-footer refused" "$S" sync --no-github --pr-footer "$T/bad-footer.md" "$P"
t  "refused footer changes nothing" cmp -s "$P/.segoy/manifest.json" "$T/m.before"
# shellcheck disable=SC2016  # backticks are Markdown
printf 'note\n\n```segoy\n{"v": 1, "kind": "run", "skill": "segoy-sync", "repo": "o/r", "started": "2026-01-01T00:00:00Z", "finished": "2026-01-01T00:01:00Z", "outcome": "ok", "next": "owner: review"}\n```\n' > "$T/good-footer.md"
t  "valid --pr-footer accepted" "$S" sync --dry-run --no-github --pr-footer "$T/good-footer.md" "$P"
mkdir "$T/plain"
tn "repo without manifest refused" "$S" sync --no-github "$T/plain"
tn "--pr with --dry-run refused" "$S" sync --pr --dry-run "$P"

exit "$fail"
