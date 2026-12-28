# Task: brain-gate-sync-<repo>

Records your Gate 1 and Gate 2 decisions in the brain when you merge or close a `segoy:plan` or `segoy:impl` PR in a project repo. Skill: `segoy-gate-sync`. **One task per project repo**, like `brain-plan-promote-<repo>`.

## Settings

| Setting | Value |
|---|---|
| Name | `brain-gate-sync-<repo>` |
| Repositories | `<owner>/<brain>` **first**, then `<owner>/<repo>` |
| Model | Sonnet |
| Trigger | GitHub event → **`<owner>/<repo>`** (the project, not the brain) → **Pull request → closed**. Filter: **Labels** is one of `segoy:plan`, `segoy:impl` (if the form only takes one value, use two tasks, one per label). No "Is merged" filter: closing without merging must fire too |
| Schedule | daily, **05:10** in your time zone (the catch-up run, ADR-027). With several projects, set each one 10 minutes later |
| Connectors | **remove all** |

## Prompt

```
Preflight: if `ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN` is set, stop and say which one. Print the name, never the value.
Run the segoy-gate-sync skill for the closed pull request in the GitHub trigger context;
without a trigger context, do its catch-up run.
Follow .claude/skills/segoy-gate-sync/SKILL.md (in the brain checkout) exactly.
Change only the idea's issue in the brain; never write to <owner>/<repo>.
```

## Notes
- Gate 1 merged → `state:building` (and `project-implement` fires on the same merge). Gate 2 merged → `state:done`, brain issue closed (and `project-retro` fires).
- Gate 2 closed without merging → the brain issue asks: `retry`, `park` or `reject`.
- The daily catch-up run records every gate PR closed 2 hours to 14 days ago that the brain has no comment on, at most 5 per run. **Run now** does the same at once.
- Closing without merging → the brain issue asks you: `replan`, `park` or `reject`. Answer and add `answered`. After `replan`, the next daily run of `brain-plan-promote-<repo>` makes the new plan, or **Run now** at once.
- After `retry` on a closed Gate 2 PR, also comment `retry` on the merged Gate 1 PR in the project: `project-implement` cannot see the brain.
