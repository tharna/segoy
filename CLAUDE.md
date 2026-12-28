# Segoy

Segoy is an open-source kit on Claude Code + GitHub that turns words into products: it takes captured ideas, refines and researches them, and shapes them with the owner into a product plan. A builder makes it real: an external one, or Segoy's own (`builder` in `.segoy/config.yml`, ADR-023). This repo is the generic tool. It is public. A separate private "brain" repo holds everything personal. The owner's brain is called Roke, and the docs use that name for "the brain" throughout.

Otak captures ideas and nothing else (ADR-025). Its Android app lives in its own repo; its spec is `docs/otak-app-spec.md`. The idea studio's spec is `docs/idea-studio-spec.md`. The contract between skills and all readers of their output is `docs/protocol.md`. Any change to what a skill posts (comments, PR bodies, labels) must keep that protocol valid.

Read before working: `docs/prd.md`, `docs/architecture.md`, `docs/workflows.md`, `docs/brain-design.md`. Current milestones and tasks: `docs/implementation-plan.md` and the GitHub issues it links to. `docs/bootstrap-plan.md` is history.

## Hard rules

1. **Nothing personal in this repo.** No names, e-mail addresses, private project names, preferences, or content from a brain repo. Examples use placeholders (`<owner>`, `I-20260101-1`, "example idea"). If personal information appears in a request, put it in the brain repo instead and say so.
2. **Never push to `main`. Never merge.** Work on `claude/<kind>-<slug>` branches and open PRs.
3. **Plan before building.** For anything beyond a trivial fix, write the plan (in the PR description or `docs/specs/<id>/plan.md`) and wait for approval.
4. **Thin triggers, fat skills.** Procedure goes in `kit/**/SKILL.md`. Files in `tasks/` only say which skill to run on which event, plus setup notes.
5. **Verify platform behaviour, do not assume it.** Claude Code cloud features change. If the docs here disagree with what you observe, stop and report; then fix the docs in the same PR as the code.
6. **Generic first.** Every value that differs per user comes from `.segoy/config.yml` in the target repo.

## Layout

- `design-system/` — the Segoy design system (tokens, brand book, `sg-` CSS components, `scripts/build.py`). Source of truth for every Segoy UI, including the Otak app. Do not add hues; add a component here before building it elsewhere.
- `kit/common/` — vendored into every repo (leak guard).
- `kit/project/` — vendored into project repos (implement, review, retro).
- `kit/brain/` — template for a brain repo (capture, triage, spec, plan, promote, knowledge, review).
- `tasks/` — scheduled-task prompts and setup instructions.
- `scripts/segoy` — `init brain`, `init project`, `sync`, `doctor`. POSIX shell, `git`, `gh`, `jq` only.
- `tests/` — fixtures and checks.
- `docs/` — design docs, ADRs (`docs/adr/`), pipeline output (`docs/specs/`, `docs/retros/`).
- `.claude/` — this repo's own vendored copy of the kit. Do not edit by hand; change `kit/` and run `scripts/segoy sync .`.

## Commands

- Build design system and check contrast: `python3 design-system/scripts/build.py` (`--check` to only check)
- Lint scripts: `shellcheck -x scripts/segoy scripts/lib/*.sh tests/*.sh` (CI also picks up `kit/**/*.sh`)
- Lint skills: `scripts/segoy doctor --skills` (frontmatter and required sections)
- Validate `segoy` blocks: `scripts/segoy doctor --protocol <file>` (rules in `docs/protocol.md`)
- Set up a brain: `scripts/segoy init brain <checkout>`; check it: `scripts/segoy doctor <checkout>`
- Tests: `tests/run.sh`
- Sync kit into this repo: `scripts/segoy sync .`

(Commands appear as milestones deliver them; if one is missing, it has not been built yet.)

## Skill format

Every `SKILL.md`:

```markdown
---
name: <kebab-case>
description: <one sentence: when to use this skill>
---
## Inputs
## Preconditions (exit quietly if not met)
## Procedure (numbered, imperative, each step checkable)
## Output contract (files, labels, comments, PRs — exact names and formats)
## Stop conditions and budget
## Never
```

Keep skills under ~150 lines. Put long templates in sibling files and reference them. Write for a reader with no prior context: the skill runs in a fresh cloud session.

## Conventions

- Idea IDs `I-<yyyymmdd>-<n>`; decision IDs `D-<yyyymmdd>-<n>`.
- Branches `claude/<spec|plan|impl|retro|review|chore>-<id-or-slug>` where the session may create them. Cloud runs are often assigned a random `claude/*` branch and should use it; pipeline artefacts are identified by label and idea ID, never by branch name (ADR-020).
- PR labels `segoy:spec|plan|impl|retro|review|knowledge`.
- Commits: `<id or area>: <imperative summary>`.
- Markdown: relative links, YAML frontmatter on pipeline files, no wiki-link syntax.
- ADRs: `docs/adr/NNN-title.md` with Context / Decision / Consequences / Revisit when.

## How Segoy changes arrive (dogfooding)

Segoy is also a Segoy project. Ideas about Segoy come in from the owner's brain as Gate 1 PRs (`segoy:plan`) adding `docs/specs/<id>-<slug>/`. After the owner merges one, `segoy-implement` builds exactly that plan and opens one `segoy:impl` PR (Gate 2) with evidence per acceptance criterion; after Gate 2, `segoy-retro` writes `docs/retros/<id>.md`. Changing `kit/` here changes every repo that syncs it, so plans that touch skills must include a fixture or dry-run step.

Work already planned in `docs/implementation-plan.md` is tracked as GitHub issues with milestones here, and needs no idea in the brain. Take one issue per PR, plan first (rule 3), and close it with `Closes #<n>`.

## Definition of done for a PR here

- Shell passes shellcheck; skills pass the frontmatter lint; tests pass.
- A changed skill has an updated fixture or a dry-run transcript in the PR.
- Docs updated where behaviour changed.
- No personal data (the leak check passes).
- PR body: what, why, how verified, follow-ups.
