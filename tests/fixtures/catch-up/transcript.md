# Catch-up dry runs (#56)

Written by hand on 2026-12-28 by following the edited skills step by step; no model ran them as a scheduled task. The script output is what `catch-up.sh` prints for the matching case in `tests/check-catch-up.sh`, against the fake `gh` in this folder. Each numbered line is one tool call. Nothing was posted, labelled or pushed.

## Empty run: respond

1. Shell: the prompt's preflight check of the two key variables → not set.
2. Skill: load `segoy-respond`. No trigger context → sweep mode.
3. Shell: `.claude/scripts/catch-up.sh respond` → `nothing: no unhandled reply and no untriaged capture`. End.

## Empty run: plan

1. Shell: preflight → not set.
2. Skill: load `segoy-plan`. No trigger context → catch-up.
3. Shell: `ls` the working directory → `brain/`, `app/`.
4. Shell: `brain/.claude/scripts/catch-up.sh plan` → `nothing: every merged spec has its plan`. End; `segoy-promote` is not loaded.

## Empty run: gate-sync

1. Shell: preflight → not set.
2. Skill: load `segoy-gate-sync`. No trigger context → catch-up.
3. Shell: `ls` the working directory → `brain/`, `app/`.
4. Shell: `brain/.claude/scripts/catch-up.sh gate-sync` → `nothing: every closed gate PR and report is in the brain`. End.

## Empty run: implement

1. Shell: preflight → not set.
2. Skill: load `segoy-implement`. No trigger context → catch-up.
3. Shell: `.claude/scripts/catch-up.sh implement` → `nothing: every merged plan is built, and no Gate 2 PR waits for a revision`. End.

## Empty run: retro

1. Shell: preflight → not set.
2. Skill: load `segoy-retro`. No trigger context → catch-up.
3. Shell: `.claude/scripts/catch-up.sh retro` → `nothing: every merged implementation has its retro`. End.

## Missed event, then the next run: respond

- First sweep: `todo triage - u/1 since 2026-01-09T08:00:00Z`. Read issue 1 again: still no agent comment. `segoy-triage` runs on it: it lists `kind:idea` and `kind:task` issues updated today, finds `I-20260110-1` on a task triaged earlier today, and takes `I-20260110-2`. One comment, whose `run` block has `"trigger": "catch-up"`.
- Next sweep: the issue has `kind:idea` and a `segoy` block → `nothing: …`.

## Missed event, then the next run: implement

- First daily run: `todo build I-20260101-1 u/7 since 2026-01-09T08:00:00Z`. Build mode for that Gate 1 PR. Right before pushing it looks again: no `segoy:impl` PR for the ID → opens the Gate 2 PR; both `run` blocks have `"trigger": "catch-up"`.
- Next daily run: a `segoy:impl` PR for the ID exists → `nothing: …`. The same if the owner has closed that PR.

## Two runs at the same time: implement

- The owner comments `retry` and presses Run now a few minutes before the daily run. Both print the same `todo build` line and build. The first opens its PR. The second looks again right before pushing, finds a `segoy:impl` PR for the ID that was opened after it started, pushes nothing and ends.

## GitHub cannot be reached: retro

- `.claude/scripts/catch-up.sh retro` → exit 2, `catch-up.sh: error: gh api … failed: gh: Bad gateway (HTTP 502). This does not mean there is nothing to do.` The run ends with that error as its result and posts nothing. The next daily run finds the same work.
