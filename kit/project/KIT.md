# kit/project

Vendored into project repos by `segoy init project` (on top of `kit/common`):

- `CLAUDE.md.tmpl` → `CLAUDE.md`, filled with the repo name and the brain's `ways/public/` (`--ways`), leak-checked before it is written. An existing `CLAUDE.md` is never touched.
- `.claude/settings.json` + `.claude/hooks/leak-check-commit.sh`: blocks a `git commit` when the leak check finds something, crashes, takes longer than 45 seconds, or cannot tell which repo is meant (single-repo sessions only; hooks do not run with two repos). Needs `jq`, and Claude Code 2.1.295 or later for `onFailure`.
  - Checked: staged content, changed tracked files on disk even if not staged, and untracked files when the command also runs `git add`. Follows `cd` and `git -C` with literal paths.
  - Not seen: files the same command creates, aliases, scripts that commit, merges and rebases. The workflow below catches those.
  - It checks about 30 files a second, so a commit of more than about 1,300 files runs out of time. Split it.
  - If the hook file itself is missing, every Bash call is blocked. Restore the file with the Write tool.
- `.claude/scripts/project-leak-check.sh`: `leak-guard.sh` with this repo's `leak_skip_rules` / `leak_exclude` from `.segoy/config.yml`. Used by the hook and the workflow.
- `.github/workflows/segoy-leak-check.yml`: the same check on every PR (ADR-017 layer 2).
- `.segoy/labels.json`, `.segoy/config.yml.tmpl`, `docs/specs/`, `docs/retros/`.
- Skills (`segoy-implement`, `segoy-retro`) and agents (`implementer`, `verifier`) arrive in M3 PR 2.
