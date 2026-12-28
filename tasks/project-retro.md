# Task: project-retro (one per project repo)

Writes the retro after you merge a Gate 2 PR. Skill: `segoy-retro`.

| Setting | Value |
|---|---|
| Repository | `<owner>/<repo>` only |
| Model | Sonnet |
| Trigger | GitHub event → `<owner>/<repo>` → **Pull request → closed**; filters **Is merged** = true, **Labels** contains `segoy:impl` |
| Schedule | daily, **06:40** in your time zone (the catch-up run, ADR-027). With several projects, set each one 10 minutes later |
| Connectors | **remove all** |

## Prompt

```
Preflight: if `ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN` is set, stop and say which one. Print the name, never the value.
Run the segoy-retro skill for the merged segoy:impl pull request in the GitHub
trigger context; without a context, do its catch-up run.
Follow .claude/skills/segoy-retro/SKILL.md exactly. Push only to a new claude/ branch.
```

## Notes
- The retro is a small PR (`segoy:retro`) adding `docs/retros/<id>-<slug>.md`. Merge it when it reads right.
- The daily catch-up run writes the retro of the oldest Gate 2 PR merged 2 hours to 14 days ago that has none, one per run. **Run now** does the same at once. After a failed run or a closed retro PR, comment `retry` on the merged Gate 2 PR.
- The brain learns from it later (weekly review, M5).
