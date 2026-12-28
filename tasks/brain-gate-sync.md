# Task: brain-gate-sync-<repo>

Records your Gate 1 and Gate 2 decisions in the brain when you merge or close a `segoy:plan`, `segoy:product` or `segoy:impl` PR in a project repo, and a builder's report when you merge its `segoy:retro` PR. Skill: `segoy-gate-sync`. **One task per project repo**, like `brain-plan-promote-<repo>`.

## Settings

| Setting | Value |
|---|---|
| Name | `brain-gate-sync-<repo>` |
| Repositories | `<owner>/<brain>` **first**, then `<owner>/<repo>` |
| Model | Sonnet |
| Trigger | GitHub event → **`<owner>/<repo>`** (the project, not the brain) → **Pull request → closed**. One filter: **Labels** **is one of** `segoy:plan`, `segoy:product`, `segoy:impl`, `segoy:retro`. Not four filters: all filters must match, so four would never fire. No "Is merged" filter: closing without merging must fire too |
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
- "Is one of" is in the [documentation](https://code.claude.com/docs/en/routines) (checked 2026-12-28), but has not been tried with these labels. If the form takes only one value, make one task per label, with the same settings and prompt, and the daily schedule on only one of them.
- `segoy:product` works like `segoy:plan`: merged → `state:building`, and the external builder takes over; closed → the same question.
- `segoy:retro` with a `report` block, merged: a comment on the idea; the last report (`"final": true`) also sets `state:done` and closes the issue. A broken report gets a comment that says what is wrong, and the builder must open a new report PR.
- `segoy:retro` without a `report` block comes from Segoy's own builder: the run starts, changes nothing and ends.
- Gate 2 closed without merging → the brain issue asks: `retry`, `park` or `reject`.
- The daily catch-up run records every gate PR and report closed 2 hours to 14 days ago that the brain has no comment on, at most 5 per run. **Run now** does the same at once.
- Closing without merging → the brain issue asks you: `replan`, `park` or `reject`. Answer and add `answered`. After `replan`, the next daily run of `brain-plan-promote-<repo>` makes the new plan, or **Run now** at once.
- After `retry` on a closed Gate 2 PR, also comment `retry` on the merged Gate 1 PR in the project: `project-implement` cannot see the brain.
