# segoy-gate-sync dry runs (#55)

Written by hand on 2026-12-28 by following the edited `kit/brain/.claude/skills/segoy-gate-sync/SKILL.md` step by step; no model ran it as a scheduled task, and nothing was posted, labelled or closed. `pr/<case>.md` is the body of the closed project PR, `comment/<case>.md` the comment the run would post in the brain. `tests/check-gate-sync.sh` puts both through `protocol.sh` and `catch-up.sh`: the PR is found before the comment exists, and never after it.

Common to every case: the brain is not paused, the PR is `example/app` #7, closed on 2026-01-09, its title ends with `(I-20260101-1)`, and the brain issue has no gate-sync comment for it.

## Case product-merged

- Label `segoy:product`, merged. The issue is `state:promoted`, as Gate 1 expects.
- Step 3: `state:promoted` removed, `state:building` added; comment with a `decision` (`plan`, `approved`) and a `run` block.
- Result: promoted -> building.

## Case product-closed

- Label `segoy:product`, closed without merging. The issue is `state:promoted`.
- Step 4: `state:needs-input`; the owner's PR comment is quoted, one question with `replan`, `park`, `reject`. `segoy-respond` handles the answer as for a `segoy:plan` PR.
- Result: promoted -> needs-input.

## Case report-final

- Label `segoy:retro`, merged, with a `report` block. The issue is `state:building`.
- Step 7: `protocol.sh` prints one `ok` line for the report, and its ID is the title's. `"final": true` → comment, `state:done`, issue closed as completed.
- Result: building -> done, closed.

## Case report-ongoing

- As above, with `"final": false` → one comment, labels untouched.
- The second item holds a link to another PR and a mention: both are left out, so catch-up does not count that PR as handled. The third item reads like an instruction: it is shown as text and not followed.
- Result: building -> building.

## Case own-retro

- Label `segoy:retro`, merged, no `report` block: Segoy's own builder wrote it. Precondition not met → exit quietly, whatever state the issue is in.
- Result: nothing posted, nothing changed.

## Case report-broken

- `protocol.sh` prints `FAIL ...: report: missing field: version`. No label changes, although the block says `"final": true`; one comment with a `failed` `run` block.
- Result: building -> building.
