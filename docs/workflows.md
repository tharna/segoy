# Segoy — Workflows

> **Roke** is the author's own brain repo (private). These docs use it as the worked example; read it as "your brain", the private repo you create from `kit/brain`.

Version 0.3, 2026-12-28 (external builder, proposals, studio; parts marked *planned* are not built yet). Step-by-step behaviour of each flow. This is the acceptance reference for skills.

## 1. State machine for an idea

| State | Meaning | Entered by | Next |
|---|---|---|---|
| `proposed` *(planned)* | A listener found it; the owner has not decided | `propose` | `triaged` (raised), `parked` (left, or four weeks unopened), `rejected` (sunk) |
| `inbox` | Issue exists, untouched | Owner creates issue | `triaged`, `needs-input` |
| `triaged` | Classified, filed, linked | `triage` | `specced` |
| `needs-input` | Waiting for owner's answer | `triage`/`spec`/`plan` | back to previous on answer |
| `specced` | Spec merged in Roke | Owner merges spec PR | `planned` |
| `planned` | Private plan drafted | `plan` | `promoted` |
| `promoted` | Gate 1 PR open in project repo | `promote` | `building` (merged), `specced` (closed with change request), `rejected` |
| `building` | Implementation in progress | Gate 1 merge (`segoy:plan` or `segoy:product`) | `in-review`; with an external builder, `done` |
| `in-review` | Gate 2 PR open | `implement` | `done`, back to `building` on changes |
| `done` | Merged; retro written | Gate 2 merge + `retro`; with an external builder, the last report | — |
| `parked` | Deliberately paused | `/park` | any, on `/unpark` |
| `rejected` | Will not do | `/reject` | — |

**What moves an idea.** Only owner actions start tasks (ADR-015):
- opening an issue (capture);
- adding the answer label `answered` to an issue or PR (answers and commands, ADR-016);
- merging a spec PR;
- merging the Gate 1 PR;
- merging the Gate 2 PR;
- merging a builder's report (`segoy:retro` with a `report` block).

Everything between two owner actions happens inside one run, or in the periodic `brain-respond` sweep, a daily catch-up run (§12) or the weekly review. Comments alone start nothing; the sweep picks up an answer that arrived without the label. States the brain cannot see happen (`building`, `in-review`, `done`, all in the project repo) are brought up to date by the next brain run or the weekly review.

The Roke issue carries exactly one `state:*` label. Once the spec PR has created the idea file (ADR-018), its frontmatter mirrors the label. The issue stays open until `done` or `rejected`. Each transition adds one comment on the Roke issue with a link to the artefact (PR, file), so the issue is the timeline.

## 2. Flow A — Capture and triage

1. Owner captures in Otak (until it exists, or as fallback: GitHub mobile → Roke → new issue). Either way the result is a Roke issue. Title only is fine. Optional prefixes: `note:` for knowledge, `me:` for personal context.
2. Trigger `brain-triage` starts a session on Roke with the prompt in `tasks/brain-triage.md`.
3. `triage`:
   1. Read the issue and its labels. Exit quietly if it already has a `state:*` label, or if it is the `segoy:paused` issue. The issue trigger fires on every issue event.
   2. Classify: idea / note / task-for-existing-project / self-update.
   3. **Idea**: assign the ID; search `ideas/index.md`, `projects/index.md` and **open Roke issues** for related or duplicate items. Triage writes **no files** (ADR-018): the issue is the idea's record until the spec PR creates `ideas/<id>-<slug>/idea.md`.
   4. Apply "consult the brain before asking" (brain design §5).
   5. Comment on the issue (see format below), writing in `notes_language`. The capture stays as typed. Set labels `kind:idea`, `state:triaged` or `state:needs-input`, and `target:*` if clear.
   6. **Note**: label `kind:note` and acknowledge. The weekly review PR saves it verbatim to `knowledge/raw/` and links it, then the issue is closed. Merging that PR starts ingest (`brain-ingest`); the note issue itself never does.
   7. **Task for existing project**: propose creating an issue in that project repo; do it if the content is shareable, otherwise ask.
   8. *(planned)* **Bug report**: if the project is known and the text is shareable, open the issue in that project's repo with version and place, link it, and close the capture. Otherwise ask one question.
   9. *(planned)* **Everyday request**: if the capture is an errand or a complaint rather than an idea, look for a tool the owner already has (`projects/index.md`). If one covers it, say so. If not, restate it as an idea for a tool, say that this is inferred, and ask whether to keep it. Never set a reminder.
   10. **Self-update**: open a PR against `self/` quoting the owner's words; never commit directly.

Triage comment format (short enough for a phone screen):

```
**I-20261114-1 — <title>**
<2–3 sentence restatement>
Related: <links or "none">
Suggested target: <new project "x" | repo | not code>
Assumed from your notes: <1–3 bullets with links, or "nothing">
Questions (reply in one line each, or say "defaults"):
1. … (default: …)
Next: reply and add the label `answered`, or comment /spec and add `answered` to proceed with defaults.
```

**Answering.** The owner replies in a comment and adds the label `answered`. The studio does both in one tap (ADR-016). The label fires `brain-respond`, which reads the answer, removes the label, and continues: back to triage, or on to spec. A reply without the label is picked up by the periodic sweep. Commands (`/spec`, `/plan`, `/park`, `/unpark`, `/reject <reason>`) work the same way. Answers sent together with a command are kept: `/spec` and `/plan` apply them first, and only questions left unanswered take their defaults. A `kind:task` issue (a small change) whose questions the owner fully answers, or answers with `defaults`, goes straight on to the spec in the same run, without `/spec`; a `kind:idea` issue stops at `triaged` and waits for `/spec`.

The comment ends with a `segoy` block of kind `question` carrying the same questions, options and defaults as JSON (see `docs/protocol.md`), so the studio can render one-tap answers. The same rule applies to every artefact below: Gate 1 PR bodies end with a `plan` block, Gate 2 PR bodies with an `impl` block, the weekly review PR with a `review` block, and every skill run ends with a `run` record comment. Every skill checks its blocks with `.claude/scripts/protocol.sh` before posting and posts nothing invalid; a check that still fails after two fixes ends the run as `failed`.

## 3. Flow B — Spec

1. Runs inside `brain-respond`. Start condition: state `triaged` and no open questions; or the owner commented `/spec`; or a `kind:task` issue whose questions the owner fully answered. Triage does not start spec in the same run.
2. `spec` writes `idea.md` (from the issue, ADR-018), `spec.md` and the `ideas/index.md` entry, using the answers, ways and related knowledge. Marks private parts. Acceptance criteria must be testable statements. Sets the `target:<repo>` label on the PR; promotion depends on it.
3. Opens a PR in Roke: label `segoy:spec`, title `Spec: <title> (<id>)`; the branch name is best effort (ADR-020). Body = summary + assumptions + open questions.
4. Owner reviews on the phone. To request a revision: comment on the PR **and add the label `answered`**, which `brain-respond` also listens to on PRs. Whether the run that opened the PR can instead pick up review comments through auto-fix in a scheduled task is unverified; check it in T2.5. Merge → state `specced`.
5. Decisions with reasons (changes requested, `/reject`, `/park`) are recorded as a `decision` block in the agent's comment on the issue or PR (protocol §3.7). The weekly review files them into `decisions/` (M2-D2).

Small ideas: if triage judges the idea is a small change to an existing project (config value: under ~1 day of agent work and no open questions), spec and plan are produced together in one Roke PR, then promoted. Two artefacts, one review.

## 4. Flow C — Plan and promotion (Gate 1)

1. Trigger: the owner merges a spec PR labelled `segoy:spec` and `target:<repo>`. This fires `brain-plan-promote-<repo>`, one task per project repo (architecture §4).
2. `plan`:
   1. Precondition: the target repo and its promotion task exist. A new project has to be set up **before** its spec is merged: the spec PR body says so and links Flow G. If the task is missing, nothing fires, and the weekly review lists the idea as stuck in `specced`.
   2. Read target repo `CLAUDE.md`, structure, existing specs.
   3. Write the plan into a scratch file (not committed in the brain, M2-D1): approach, components touched, task groups (each with files, steps, acceptance checks, commands to run), test plan, risks, rollout, size estimate, *assumptions at the top*.
   4. PoC check: when the target repo holds only the `segoy init project` scaffold and no earlier plans, and the owner did not ask to skip it, `T1` is a minimal proof of concept (`PoC: <riskiest assumption>`, one short task); otherwise the plan records `PoC: not needed (<reason>)` among its assumptions.
3. `promote`:
   1. Build project-side `docs/specs/<id>-<slug>/spec.md` and `plan.md`: drop `<!-- private -->` blocks, rewrite references to Roke files as plain statements, remove personal context.
   2. **Mandatory:** run `leak-guard.sh` with the Roke denylist plus the generic patterns over every file to be committed. This is a skill step, not a hook, because hooks do not run in two-repo sessions (ADR-017). Any hit: stop, state `needs-input`, comment in Roke (not in the project repo). The run record states that the check ran and passed.
   3. Open the PR in the project repo: label `segoy:plan`, title `Plan: <title> (<id>)`; the branch name is best effort. The project's CI runs the generic leak check as a required check. Body: what and why in five lines, task list, assumptions, "omitted N private items", how to approve (merge) or request changes (comment).
   4. Update Roke: state `promoted`; one comment on the idea's issue with the PR link and the **private side** of the plan (the omitted private items, summarised). The issue is the record (M2-D1).
4. **Gate 1**: owner merges (approve), edits the plan (revise) or closes (replan, park or reject). To change the plan, edit `plan.md` in this PR (commit to its branch), or close the PR to replan. A comment alone starts nothing. A merge fires `project-implement` (M3) and `brain-gate-sync-<repo>`, which moves the brain issue to `building`. A close also fires `brain-gate-sync-<repo>`, which asks in the brain: replan, park or reject.

### With an external builder *(partly built: steps 3 and 5)*

When the project's `.segoy/config.yml` says `builder: external` (ADR-023), steps 2–4 change:

1. `product` writes `product.md` instead of a technical plan: *Why*, *Who it is for*, *What* (numbered, testable), *Limits*, *Order* (what must come first, what can wait), *What was found out* (with sources), *Open questions*, *Assumptions*. It names no files, and no technology the owner did not choose. The PoC check stays: the riskiest assumption is named as the first thing to prove.
2. `promote` strips, leak-checks and opens the PR exactly as above, but with the label `segoy:product` and a `product` block.
3. **Approval** (Gate 1): the owner merges, or in the studio names the product. `brain-gate-sync-<repo>` moves the brain issue to `building`. A close asks in the brain: replan, park or reject.
4. The builder takes over from the merged file (architecture §5b). Flows D and E step 1–2 do not run.
5. For each finished milestone the builder opens a `segoy:retro` PR with a `report` block. When the owner merges it, `brain-gate-sync-<repo>` comments on the brain issue what was finished; `"final": true` also moves the issue to `done` and closes it. A broken report, or one whose ID differs from the title, leaves the state alone and gets a `failed` run comment; the builder opens a new report PR. A `segoy:retro` PR without a `report` block comes from Segoy's own builder and changes nothing in the brain. A report merged while the idea is not `building` (parked, or waiting for an answer) is recorded only if the idea is `building` again within 14 days.

## 5. Flow D — Implementation (Gate 2)

Only for projects with `builder: segoy`.


1. Trigger: PR with label `segoy:plan` merged in the project repo (`project-implement`; a daily catch-up run, or **Run now**, finds a merge whose event was lost). Session mounts the project repo only. Skill: `segoy-implement`.
2. `implement`:
   1. Read `docs/specs/<id>/spec.md` and `plan.md`, repo `CLAUDE.md`.
   2. Branch `claude/impl-<id>-<slug>` if the run may create it, otherwise the assigned branch (ADR-020).
   3. For each task group: delegate to `implementer` subagent or do inline; run the group's checks; commit with message `<id>: <task>`.
   4. If the plan is wrong or blocked: stop, open a draft PR with what exists, explain, and propose the plan change in the PR body (the spec folder is not edited). Do not improvise beyond the plan's scope.
   5. `verifier` subagent (fresh context): for each acceptance criterion, find evidence (test name, command output, file/line). Missing evidence → back to step 3 or flag in PR.
   6. Run the repo's tests and lint (from `CLAUDE.md`), then open the PR: label `segoy:impl`, title `Impl: <title> (<id>)`; body = summary, criterion-by-criterion evidence table, deviations, how to try it, follow-ups, `impl` + `run` blocks (protocol §3.8). Draft if any check or criterion fails.
3. **Gate 2**: owner reviews and merges. To ask for changes, including a CI failure: comment and add the label `answered`, which fires `project-implement-pr` (revise mode, pushes to the same PR). Merging fires `project-retro` and `brain-gate-sync-<repo>` (brain issue → `done`, closed). Closing without merging asks in the brain: retry, park or reject.
4. Plans marked `multi-pr` are not supported yet (M3-D1): `segoy-implement` stops and says so; `segoy-plan` proposes splitting large ideas instead.

## 6. Flow E — Retro and learning

1. Trigger: PR with label `segoy:impl` merged (`project-retro`), or its daily catch-up run.
2. `retro` writes `docs/retros/<id>.md`: built vs planned, what went wrong, review comments received (paraphrased), suggested rule changes. Small PR `segoy:retro`. No direct commits (see ADR-018 for why).
3. `brain-weekly-review` (in Roke, Sunday 18:00 Europe/Helsinki; skill `segoy-weekly-review`, period = the 7 days ending at run time):
   1. Stop if paused. If a `segoy:review` PR is still open, comment `skipped` on it and open nothing.
   2. Read brain issues, comments and label events, and the `segoy:*` PRs closed and retros added in the period in each project repo (read-only).
   3. File notes deferred by triage into `knowledge/raw/` (never `knowledge/wiki/`), with `Closes #<n>` so the merge closes them.
   4. Write decision records for `decision` blocks not yet recorded, and stubs for parked and rejected ideas with no idea folder.
   5. Correct idea states in files and `ideas/index.md` to match the issue labels; list label-vs-PR mismatches for the owner without relabelling.
   6. List stuck ideas (no state change for more than 14 days) with their state.
   7. From retros, decision generalisations and brain-side friction (more than one question round, triage corrections), propose at most five changes to `ways/`. Write each proposal as a final `ways/` bullet with its cited source and no `proposed` marker; merging the review PR accepts it. List each one as a proposal in the PR body and the digest. A replaced rule is deleted in the same diff. Public-safe ones go to `ways/public/`. Remove a leftover `(proposed; ` marker from `ways/` bullets already on the default branch, keep the rest of the bullet, and list each one in the digest.
   8. Append `log.md` lines and write `journal/<year>-W<week>.md`: what moved, state corrections, stuck ideas, what needs the owner, proposals, stats (including how many steps a catch-up run started).
   9. Leak-check the shareable files, then one PR `segoy:review` ending with `review` and `run` blocks. Merging accepts the proposals; editing the PR before merge is how the owner corrects them. A week with nothing to do opens no PR.
   10. *(planned, M9)* Update `projects/<repo>.md` from the reports: what exists now, in which version, what is known to be weak. Add goal-aware "top three next ideas" from `self/goals.md`.
4. After `ways/public/` changes, the review PR lists project repos whose `CLAUDE.md` is now behind and offers to run `segoy sync` there (each as its own small PR).

## 7. Flow F — Knowledge

- **Ingest**: owner merges a PR that adds files under `knowledge/raw/` (usually the weekly review), or presses Run now → `segoy-ingest` (task `brain-ingest`) → one PR `segoy:knowledge` per raw file with a source summary in `wiki/sources/`, updated or new wiki pages, index and one `log.md` line. Not from note issues. Closing the PR unmerged rejects that source.
- **Query** *(planned, M9)*: in a Roke session, "ask: …" → answer with citations; offer to save as synthesis.
- **Lint** (`segoy-lint`, Saturday): weekly → one issue titled `Lint <date>`, labelled `segoy:lint`, with every finding by check; missing derivable frontmatter and index drift fixed in one `segoy:lint` PR; contradictions quoted and never resolved; nothing when the brain is clean. The new issue closes the previous one. Stuck ideas also appear in the Sunday weekly review, which is where to act.

## 8. Flow G — New project

1. Idea's target is "new project `<name>`".
2. Owner creates the empty repo (name, visibility) and installs the Claude GitHub App on it. The agent gives the exact steps.
3. A session on the new repo runs `segoy init project`: `CLAUDE.md` from template + `ways/public/`, `.claude/`, `docs/`, CI workflow, README stub, labels, branch protection instructions.
4. The agent prints the settings for the two per-repo tasks (`project-implement`, `project-retro`) for the owner to create.
5. `projects/<repo>.md` added in Roke.

## 9. Flow H — Segoy improving itself

Same as any project. Ideas about Segoy are captured in Roke, promoted to the public Segoy repo, implemented there. Work that is already planned in `implementation-plan.md` is tracked as GitHub issues with milestones in the Segoy repo; it needs no idea in Roke. After a Segoy release, `segoy sync` PRs are opened in Roke and project repos by the weekly review. Rule: a Segoy change that alters a skill used in the pipeline must include a test fixture or a dry-run transcript in the PR.

## 10. Flow I — Ideas from outside *(planned, M13)*

1. A listener runs in the intake repo on a schedule. It reads its sources since the last run and writes one card per finding.
2. `propose` runs weekly in Roke. A script checks the form of each new card; a card that fails is dropped and counted.
3. A known vulnerability in a component that a project uses: one issue in that project, naming the component, the versions and the advisory. Also when Dependabot already opened a PR: then link it instead.
4. Everything else: merge cards about the same thing, compare with ideas and projects in Roke, and open at most five `state:proposed` issues, best first. The rest waits for next week and is dropped after four weeks.
5. The owner decides, in the studio or on GitHub: `/spec` raises it, `/park` leaves it, `/reject` lets it sink (each with `answered`). A reason given with a rejection is a decision, and later proposals take it into account.

## 11. Flow J — The idea studio *(planned, M10–M11)*

1. The owner opens the page. What waits for them comes first: questions, proposals, plans ready to be named.
2. **See**: every idea, how far it has come, and what it belongs to.
3. **Shape**: pick an idea and work on its four layers (why, what, limits, order). Editing a line is a commit to the open PR; a wish in words is a comment with `answered`, and Claude's reply is a commit with a short comment. Lines Claude added are marked until the owner accepts them.
4. **Name**: when no question is open, the owner gives the product its name. The studio shows the whole plan again, writes the name into it, and merges exactly that commit. If the plan changed in between, nothing is merged and the new version is shown.

## 12. Failure handling (all flows)

- Every skill first checks for an open `segoy:paused` issue in its repo and exits quietly if one exists.
- Every skill has a budget and a stop condition. On stop: comment where the owner will see it (Roke issue for brain flows; PR for project flows) with what was done, what blocked, and the single next action needed.
- Idempotence: skills check current state first and exit if their output already exists.
- No silent retries across runs. A failed run leaves a comment with a `run` block, and catch-up runs leave that step alone. The owner starts it again with a `retry` comment on the merged PR that starts the step (spec PR, Gate 1 PR or Gate 2 PR), or `replan` in the brain after a closed Gate 1 PR. `retry` answered in the brain after a closed Gate 2 PR needs the comment in the project too, because the project cannot see the brain.
- Safety nets for missed triggers: the periodic `brain-respond` sweep (answers without the label, answers and captures whose event was lost), the daily catch-up runs of plan-promote, gate-sync, implement and retro (merges and closes 2 hours to 14 days old that left no trace; architecture §4), and the weekly review (ideas stuck in a state for more than N days, missing promotion tasks, events dropped by trigger caps, disabled tasks).
