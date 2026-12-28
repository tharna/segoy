# Tasks: project-implement and project-implement-pr (one pair per project repo)

Build the approved plan after Gate 1, and revise the Gate 2 PR on your comments. Skill: `segoy-implement` (in the project's `.claude/skills/`, from `segoy init project`). A task takes one GitHub event, so these are **two tasks with the same prompt**.

## Settings

| Setting | `project-implement` | `project-implement-pr` |
|---|---|---|
| Repository | `<owner>/<repo>` only (never the brain, ADR-008) | same |
| Model | Opus (M3-D5) | Opus |
| Trigger | GitHub event → `<owner>/<repo>` → **Pull request → closed**; filters **Is merged** = true, **Labels** contains `segoy:plan` | GitHub event → `<owner>/<repo>` → **Pull request → labeled**; filter **Labels** contains `answered` |
| Schedule | daily, **06:10** in your time zone (the catch-up run, ADR-027). With several projects, set each one 10 minutes later | none (the catch-up run of `project-implement` covers it) |
| Connectors | **remove all** | **remove all** |

## Prompt (both)

```
Preflight: if `ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN` is set, stop and say which one. Print the name, never the value.
Run the segoy-implement skill for the pull request in the GitHub trigger context
(build mode for a merged segoy:plan PR, revise mode for a segoy:impl PR labelled
answered). Without a trigger context, do its catch-up run.
Follow .claude/skills/segoy-implement/SKILL.md exactly. You may push to a new
claude/ branch, and, in revise mode, to that PR's own head branch. Never push to
the default branch.
```

## Notes
- Single-repo session: the commit hook's leak check runs on every commit.
- The verifier subagent runs on Sonnet (`.claude/agents/verifier.md`); change it there if it misses things.
- The daily catch-up run of `project-implement` takes one item: the oldest plan merged 2 hours to 14 days ago that has no `segoy:impl` PR, or a Gate 2 PR that still waits with `answered`. **Run now** does the same at once.
- To build a plan again after you closed its Gate 2 PR, or after a run failed: comment `retry` (alone on the first line) on the merged Gate 1 PR, then wait or press **Run now**.
- With `builder: external` in `.segoy/config.yml` these tasks do nothing.
- If CI fails on the Gate 2 PR, comment "fix CI" (or what you see) and add `answered` (M3-D3).
