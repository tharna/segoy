# Changelog

All notable changes to Segoy. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/). Each version has a `v<x.y.z>` tag and a GitHub release. Before 1.0, a minor version may break things; the entry says how to move.

A version that needs more than `segoy sync` has a note in [`migrations/`](migrations/README.md); `segoy sync` lists the ones a repo has not had yet.

## Unreleased

### Fixed
- The commit leak check fails closed (#58): a crash, a timeout, a missing `jq` or a path it cannot follow blocks the commit and says why. It now also sees `git -C`, `git -c`, `git commit -a`, `git add x && git commit`, renamed files and staged content that differs from the disk, and accepts file names with spaces. Run `segoy sync` in project repos; one that changed `.claude/settings.json` gets a conflict to merge by hand. Needs Claude Code 2.1.295 or later.
- The `segoy-leak-check` workflow checks renamed files and handles any file name (#58).
- `leak-guard.sh` exits 2 when a pattern cannot be checked, such as an invalid denylist line, instead of passing (#58). Run `segoy sync` in the brain too, and fix any denylist line it names.

## 0.3.0 - 2026-12-28

### Added
- `segoy-gate-sync` follows an idea through an external builder (#55). A merged `segoy:product` PR moves the idea to `building`; a closed one asks: replan, park or reject. A merged `segoy:retro` PR with a `report` block becomes a comment on the idea, and the last report (`"final": true`) also sets `done` and closes the issue. A retro without a `report` block changes nothing, so projects with `builder: segoy` go through the same states as before. Run `segoy sync` in the brain, then change the label filter of each `brain-gate-sync-<repo>` task (`migrations/0.3.0.md`).

### Fixed
- `catch-up.sh plan` counts `segoy:product` PRs as plans. Before, `replan` after a closed product PR was ignored when the spec was merged more than 14 days ago, and an idea taken out of parking was planned again unasked (#55).

## 0.2.0 - 2026-12-28

### Decided
- Segoy ends at the product plan, and each project says who builds (ADR-023). An idea studio as a static web page (ADR-024). Otak only captures (ADR-025), with separate doors for the owner's words and other people's (ADR-026). Subscription only, no usage-based costs (ADR-027). The work is planned in `docs/implementation-plan.md`.

### Added
- Brain skill `segoy-weekly-review` and task `tasks/brain-weekly-review.md` (Sunday 18:00 Europe/Helsinki): one `segoy:review` PR a week with the journal digest, notes filed to `knowledge/raw/`, decision records, parked and rejected idea stubs, state corrections, stuck ideas and at most five ways proposals; nothing in an empty week (I-20261116-2). Run `segoy sync` in the brain and create the task by hand.
- Protocol `review` block (§3.9), validated by `protocol.sh`.
- Brain skill `segoy-ingest` and task `tasks/brain-ingest.md` (merged brain PR, plus Run now): one `segoy:knowledge` PR per new file under `knowledge/raw/`, with a source summary, updates to every wiki page the source bears on, new pages only where none exists, the wiki index and one `log.md` line; raw files are never changed (I-20261116-6). New template folder `knowledge/wiki/sources/`. Run `segoy sync` in the brain, create the task by hand and press Run now once to ingest raw files already there.
- Brain skill `segoy-lint`, task `tasks/brain-lint.md` (Saturday 18:00 Europe/Helsinki, Haiku) and helper `.claude/scripts/brain-lint.sh`: one `Lint <date>` report issue a week with contradictions (quoted, never resolved), orphan and stale wiki pages, missing frontmatter, index drift and stuck ideas, plus at most one `segoy:lint` PR that fixes only derivable frontmatter and index rows; nothing when the brain is clean (I-20261116-7). New label `segoy:lint`. Run `segoy sync` in the brain (it adds the label) and create the task by hand.

- `segoy doctor` fails when a repo's Claude settings or workflows name `apiKeyHelper`, `ANTHROPIC_API_KEY` or `ANTHROPIC_AUTH_TOKEN`, or hold a literal Anthropic API key (ADR-027). It prints the file, line and name, never the value.
- Every task prompt starts with a preflight line that stops the run if an API key is set, and `tasks/README.md` says how to keep runs on the subscription. Existing tasks do not change by themselves: paste each prompt from `tasks/` into its task again.

- Catch-up runs find work that never started (ADR-027, #56). New helper `.claude/scripts/catch-up.sh` and a daily schedule for `brain-plan-promote-<repo>`, `brain-gate-sync-<repo>`, `project-implement` and `project-retro`; the `brain-respond` sweep also finds captures that were never triaged and labelled answers whose event was lost. Merges, closes and captures 2 hours to 14 days old are picked up once. Run `segoy sync`, then follow `migrations/0.2.0.md`.
- Protocol: optional `run` field `trigger` (`catch-up`). The weekly review counts the steps started that way (`stats.caught_up`).
- Project setting `builder: segoy | external` in `.segoy/config.yml` (ADR-023, #54). A missing value means `segoy`, so existing projects behave as before. `segoy doctor` checks the value and, for `external`, names the three tasks the project should not have. Do not switch yet: product plans are not promoted until #60 and #61 (`migrations/0.2.0.md`).
- The form of a product plan (`segoy-product/template.md` in the brain kit), the project label `segoy:product`, and protocol blocks `product` (§3.10) and `report` (§3.11), validated by `protocol.sh` (#54). Run `segoy sync` in the brain and project repos.

### Changed
- **Run now** on those tasks is a catch-up run: it takes the oldest missed item instead of the newest, leaves a merge alone for 2 hours, and no longer repeats a step whose PR was closed or whose run failed. To start such a step again, comment `retry` on the merged PR that starts it (#56).
- `segoy-implement` and `segoy-retro` exit when `.segoy/config.yml` says `builder: external`.
- The GitHub Action fallback is allowed only with a subscription OAuth token, never an API key (ADR-027).
- `segoy-respond` starts the spec in the same run when the owner fully answers a `kind:task` issue's questions (or replies `defaults`), with no `/spec` round; `kind:idea` issues still wait for `/spec`. Answers sent together with `/spec` or `/plan` are now applied, and only unanswered questions take defaults (I-20261116-8). Run `segoy sync` in the brain.
- Every kit skill that posts or writes `segoy` blocks has the same "Check blocks before posting" step: run `.claude/scripts/protocol.sh`, post only on exit 0, fix and re-check at most twice, else post only a `failed` `run` block. `segoy-spec` writes `target` without owner, gives its revise `decision` block `idea` (never `subject`) with a new *Revise comment* template, and recounts the PR body's `spec` block after a revision. `tests/check-kit-blocks.sh` checks every block example in the kit (I-20261116-4). Run `segoy sync` in the brain and project repos.
- Gate 1 PR text and `docs/workflows.md` say to edit `plan.md` in the PR or close it to replan; comment plus `answered` on a `segoy:plan` PR never started anything (I-20261116-5). Run `segoy sync` in the brain.
- `segoy-weekly-review` writes `ways/` proposals as final bullets with no `proposed` marker, since merging the review PR accepts them; the PR body and the digest list them as proposals, and a replaced rule is deleted in the same diff. Each run also removes a leftover `(proposed; ` marker from `ways/` bullets on the default branch and lists them in the digest under "Markers removed" (I-20261116-3). Run `segoy sync` in the brain; the next weekly review cleans the old markers.
- `segoy-plan` step 4 states that a target repo that is missing, or holds only the `segoy init project` scaffold with no commits of its own, counts as a new project and needs a PoC first (I-20261116-1; behaviour unchanged).

### Fixed
- `segoy-triage` numbers idea IDs from ideas and tasks updated today, so late triage cannot reuse an ID.
- `segoy sync --pr-footer` refuses a footer whose `segoy` blocks fail `protocol.sh`, and the `segoy-sync` skill lists every `run` field, after a sync PR carried `"type"` instead of `"kind"`.

## 0.1.0 - 2026-11-16

First version used end to end: an idea captured on a phone went through spec, plan (Gate 1), implementation (Gate 2) and retro.

### Added
- Brain kit (`kit/brain`): folder skeleton, labels, config, and the skills `segoy-capture`, `segoy-triage`, `segoy-respond`, `segoy-onboard`, `segoy-spec`, `segoy-plan`, `segoy-promote`, `segoy-gate-sync` (M1, M2).
- Project kit (`kit/project`): `CLAUDE.md` template with the brain's public ways, the skills `segoy-implement` and `segoy-retro`, the `implementer` and `verifier` agents, a leak-check commit hook and CI workflow (M3).
- Common kit (`kit/common`): `leak-guard.sh`, `strip-private.sh`, `protocol.sh`, and the `segoy-sync` skill.
- `scripts/segoy`: `init brain`, `init project`, `sync` (with `--pr`), `doctor` (`--offline`, `--skills`, `--protocol`).
- Protocol v1 (`docs/protocol.md`): labels and JSON `segoy` blocks `question`, `answer`, `run`, `spec`, `plan`, `decision`, `impl`.
- Scheduled-task setups in `tasks/`: triage, respond, plan-promote, gate-sync, implement, retro, kit-sync.
- Design system (`design-system/`): tokens, brand book, `sg-` CSS components, contrast check.
- ADRs 015–022 and the platform spike log (`docs/adr/`).
