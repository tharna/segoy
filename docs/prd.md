# Segoy — Product Requirements Document

> **Roke** is the author's own brain repo (private). These docs use it as the worked example; read it as "your brain", the private repo you create from `kit/brain`.

Version 0.2, 2026-12-28. Changed since 0.1: Segoy ends at the product plan and who builds is a setting (ADR-023), the idea studio (ADR-024), Otak only listens (ADR-025, ADR-026), subscription-only cost (ADR-027). Requirement numbers are kept; dropped ones say where they went.

## 1. Summary

Segoy turns words into products. It is an open-source kit on top of Claude Code and GitHub. An idea is caught wherever it turns up; agents refine and research it; you shape it into a product plan and approve that; a builder turns the plan into working software; what was built and learned flows back into your private brain.

| Part | What it does | What it does not do |
|---|---|---|
| **Otak** (public, own repository for the app) | Listens. Catches ideas, bug reports and improvement ideas: from the owner, from inside the owner's tools, and from security announcements, components and user feedback. Spec: `docs/otak-app-spec.md` | Approve, build, show status, remind |
| **Segoy** (public, this repo) | Turns an idea into a product plan: refining, research, questions, and the **idea studio** where the owner shapes it (`docs/idea-studio-spec.md`). Contains nothing personal | Decide for the owner, plan the building work (unless it is set to build) |
| **The builder** | Turns a product plan into a project plan and working software. Either an external tool of the owner's, or Segoy's own simple builder (ADR-023) | See the brain |
| **Roke** (private) | One person's brain, made from Segoy's brain template: ideas, ways of working, decisions, knowledge, personal context, and what has been built | Give agents other than Segoy's any access |

Agents that build have no access to Roke. They report back in the project repo, and Segoy files the reports.

Every other project gets its own repository, scaffolded by Segoy.

The name: in Earthsea, Segoy raised the islands by speaking their true names. Stating an idea precisely is what brings it into being.

## 2. Problem

- Ideas arrive at random moments, mostly away from a computer, and are lost or pile up unprocessed.
- Turning an idea into a working change requires many small steps (clarify, design, plan, set up, implement, test, review) that an agent can do, but only if it has durable context about the idea and about how the owner likes things done.
- Agent sessions forget. Preferences and decisions get re-explained every time.
- Personal context is valuable to agents and must not leak into public repositories.

## 3. Goals

1. **Capture in under 30 seconds from a phone**, as text, with no structure required, and from inside any tool that can open a link.
2. **A small idea → approved plan with at most two human touches** (answering clarifying questions; approving the plan). A new product may take as many turns as the owner enjoys.
3. **Approved plan → building starts with no copying or retelling.**
4. **Agents get better over time** because ways of working and decisions accumulate in Roke and are applied automatically.
5. **Nothing private reaches a public repo** without an explicit, reviewed promotion step.
6. **Segoy is reusable by anyone**: a stranger can create their own brain repo from the template and run the same pipeline.
7. **Nothing to run or pay for** beyond GitHub and a Claude subscription: no server, no usage-based costs (ADR-024, ADR-027).
8. **One place for each kind of thing**: Otak to capture, the idea studio to shape and decide, the builder to follow the building. All of it also works on plain GitHub.
9. **Ideas also come to the owner**: from security announcements, components and user feedback, as proposals to raise, leave or let sink.

### Non-goals (v1)

- Chat-bot front ends, iOS apps, any hosted backend or push relay. (The idea studio is a static web page.)
- Reminders. A need for one becomes an idea for a tool if no tool the owner uses covers it.
- A better builder. Segoy's own stays simple; queues, limits, releases and running several agents belong to an external builder.
- Self-hosted or local agent runtimes (local Claude Code still works on the same files, but nothing depends on it).
- Auto-merge of anything. Every change lands through a PR the user merges.
- Fine-tuning or embedding-based retrieval.
- Letting outside text decide anything. What others wrote can lead to a proposal, never to an action.
- Impersonation: Segoy does not send messages or make decisions as the user outside GitHub PRs/issues in the user's own repos.
- Multi-user collaboration inside one brain.

## 4. User and context

A single technical user with a Claude Pro or Max plan and a GitHub account. Works mostly from a phone for capture and review, and from a computer for deeper sessions. Comfortable reading diffs. Wants control over what is made (the product plan) and what is released, and autonomy everywhere else.

## 5. Scope decisions already made

| Topic | Decision |
|---|---|
| Capture channel | The Otak Android app (text first; voice, share sheet, widget later). Underneath, a capture is a GitHub issue in Roke, so GitHub mobile and the Claude mobile app remain working fallbacks, and are the capture path until Otak's first milestone ships. |
| Mobile app | Otak: native Kotlin, backend-free, capture only (ADR-025). |
| Shaping ideas | The idea studio, a static web page over GitHub, for computer and phone (ADR-024). |
| Who builds | A setting per project: `builder: segoy` or `builder: external` (ADR-023). |
| Cost | The Claude subscription only: no usage credits, no API keys (ADR-027). |
| Text by others | Read in a separate intake repo, never in the brain (ADR-026). |
| Runtime | Cloud, GitHub-centred: Claude Code cloud sessions and scheduled tasks with GitHub triggers. GitHub Action as fallback, only with a subscription OAuth token (ADR-027). |
| Autonomy | Two approval gates: the plan, and what gets merged. Segoy never merges. |
| Roke v1 contents | Ideas and backlog; ways of working; knowledge notes; personal context. |
| Substrate | Markdown with YAML frontmatter in git. |
| Distribution | Segoy files are vendored into each repo by a sync script. |

## 6. The lifecycle

```
capture → triage → spec → plan ──(GATE 1: you approve plan)──▶ implement → PR ──(GATE 2: you merge)──▶ retro → brain update
└───────────── private, in Roke ─────────────┘└─ promotion ─┘└──────────── in the project repo ────────────┘
```

That is the path with Segoy's own builder. With an external builder:

```
capture ┐
        ├→ triage → research → spec → product plan ──(GATE 1: you name it and approve)──▶ builder ──(your approvals there)──▶ report → brain update
proposed┘
└──────────────────────── private, in Roke ────────────────────────┘└─ promotion ─┘└───────────── in the project repo ─────────────┘
```

States of an idea (tracked as a label on its Roke issue and in the idea file's frontmatter):
`inbox → triaged → needs-input → specced → planned → promoted → building → in-review → done` plus `proposed` (found by a listener, not yet looked at), `parked` and `rejected`. With an external builder, `in-review` is not used.

## 7. Functional requirements

Priority: **M** must for v1, **S** should, **C** could/later.

### 7.1 Capture
- FR-1 (M) Creating an issue in Roke with any text captures an idea. No template required; a title alone is valid.
- FR-2 (M) A capture never blocks on the user. The agent files it and acknowledges with a comment.
- FR-3 (S) A message to a Roke cloud session beginning with "idea:" or "note:" is captured the same way.
- FR-4 (S) Captures can be knowledge ("note:", a link, a quote) rather than ideas; triage routes them to the knowledge inbox.
- FR-46 (M) Bug reports are captured like ideas. When the project is known and the text is shareable, triage opens the issue in that project's repo.
- FR-47 (S) An everyday request ("I keep forgetting which filter fits the vacuum cleaner") can become an idea for a tool. Triage first looks for a tool the owner already has, says that it inferred the idea, and never builds on it without a yes.
- FR-48 (M) No reminders are set anywhere. See the non-goals.

### 7.2 Triage
- FR-5 (M) On a new Roke issue, an agent classifies it (idea / note / task for an existing project / personal-context update), links related existing items, and labels the issue. Files are created later, by PRs the owner merges (ADR-018).
- FR-6 (M) For ideas, the agent posts a short triage comment: one-paragraph restatement, related ideas/projects, suggested target (new project, existing project, Segoy itself, not code), and up to three clarifying questions only if needed.
- FR-7 (M) Before asking a question, the agent checks Roke for an answer (ways of working, earlier decisions, personal context). Questions the brain can answer are not asked; the assumption is recorded instead.
- FR-8 (S) Duplicates are merged into the existing idea with a comment.

### 7.3 Spec
- FR-9 (M) When an idea has enough input (or the user comments `/spec`), an agent writes `ideas/<id>-<slug>/spec.md`: problem, users, outcomes, scope/non-scope, acceptance criteria, open questions, assumptions with their source in Roke.
- FR-10 (M) The spec arrives as a PR in Roke linked to the issue. Review comments are handled by the agent once the owner adds the answer label (ADR-016).
- FR-11 (S) The spec lists which parts are `shareable` and which are `private`.

- FR-49 (M) **Research** before the spec or product plan when the idea needs it: what exists already, what others tried, what it would rest on. Done by an agent that can only search and read the web, is given a question without private content, and answers with sources.

### 7.4 Plan and Gate 1
- FR-50 (M) With `builder: external`, the plan is a **product plan**: why, for whom, what, limits, what comes first, open questions, and what was found out. It names no files and no technology the owner did not choose. It is promoted as a `segoy:product` PR (ADR-023).
- FR-51 (M) Giving the product its name in the studio approves the plan. The studio shows the whole plan first, and merges exactly the version it showed.
- FR-12 (M) With `builder: segoy`: after the spec is merged (or on `/plan`), an agent writes a plan: target repo, architecture notes, task breakdown with acceptance checks, test approach, risks, estimated size.
- FR-13 (M) **Promotion**: the plan and the shareable part of the spec are opened as a PR in the target project repo under `docs/specs/<id>-<slug>/`. This PR is Gate 1. Merging it is approval. Closing it is rejection.
- FR-14 (M) The promotion PR contains no content marked `private` and passes the leak check.
- FR-15 (M) If the target repo does not exist, the agent prepares everything and tells the user the one manual step (create an empty repo), then scaffolds it once it exists.
- FR-16 (S) The user can request changes by commenting on the PR and adding the answer label; the agent revises.

### 7.5 Implement and Gate 2
FR-17 to FR-21 describe Segoy's own builder (`builder: segoy`). An external builder has its own ways, and must keep only FR-18, FR-19 and FR-22.
- FR-17 (M) When a promotion PR is merged, an agent in the project repo implements the plan's tasks on a `claude/` branch, runs the checks the plan names, and opens a PR that references the spec and lists each acceptance criterion with its evidence.
- FR-18 (M) The implementation session uses only the project repo. Roke is not available to it.
- FR-19 (M) The agent never merges. Gate 2 is the user merging.
- FR-20 (S) Review comments plus the answer label are handled by the agent. Auto-fix for CI failures is used if it works for PRs opened by scheduled tasks (to verify in M3).
- FR-21 — dropped. Large plans belong to an external builder (ADR-023).

### 7.6 Learn
- FR-22 (M) After merge, or after each finished milestone with an external builder, a short retro is written into the project repo (`docs/retros/`) as a `segoy:retro` PR: what was built, deviations from plan, problems, and suggested changes to ways of working.
- FR-23 (M) A weekly review task in Roke reads recent retros and activity and opens one PR in Roke with: status updates for ideas and projects, proposed additions or changes to `ways/`, and a short digest for the user.
- FR-24 (S) Corrections the user gives in reviews are proposed as ways-of-working entries, never applied silently.
- FR-52 (M) The brain knows what exists: the weekly review keeps `projects/<repo>.md` up to date from the reports, so that a new idea is compared with what is already built.

### 7.7 Roke as second brain
- FR-25 (M) Knowledge follows ingest / query / lint: sources stored unmodified under `knowledge/raw/`; agent-maintained pages under `knowledge/wiki/` with index and log; a scheduled lint that reports contradictions, orphans, and stale pages.
- FR-26 (M) Every agent write to Roke appends to a log and lands as a PR or a clearly attributed commit.
- FR-27 (S) "Ask Roke": in a Roke session the user can ask questions and get answers that cite files.

### 7.8 Personal context (twin)
- FR-28 (M) `self/` holds profile, goals, values, preferences, and constraints, each entry with source and date. Only user-stated or user-confirmed content is merged.
- FR-29 (M) Decisions made at gates (approve, reject, change requested, with the reason) are recorded as decision records in Roke.
- FR-30 (S) Triage and planning use goals to suggest priority and flag ideas that conflict with stated goals or constraints.
- FR-31 (C) Read-only calendar and email context through connectors, pulled on demand.

### 7.9 Segoy as a tool
- FR-32 (M) `segoy init brain` creates a brain repo's contents from the template; `segoy init project` scaffolds a project repo; `segoy sync` updates vendored files in a repo to a given Segoy version and reports local modifications instead of overwriting them.
- FR-33 (M) Scheduled-task prompts live in the Segoy repo as versioned files with setup instructions.
- FR-34 (M) Segoy's own repo is set up with `segoy init project` and developed through the pipeline.
- FR-35 (S) A plugin/marketplace manifest so the kit can also be installed as a Claude Code plugin locally.

### 7.10 Otak
Detail in `docs/otak-app-spec.md`.
- FR-36 (M) Capture text from the app into Roke in one screen; works offline with a queue.
- FR-37, FR-38, FR-39 — moved to the idea studio (7.11) for ideas, and to the builder for building (ADR-025).
- FR-40 (M) All skills emit the machine-readable blocks defined in `docs/protocol.md` so that no reader parses prose; plain GitHub use keeps working.
- FR-41 — dropped from the app. The studio has the pause switch; GitHub and the builder notify.
- FR-42 (S) Share target, home-screen widget, quick-settings tile, voice capture with on-device transcription. (Photo capture is deferred.)
- FR-43 (S) A token that can only open and read issues in the brain; optional app lock; no analytics.
- FR-45 (M) The app follows the Segoy design system (`design-system/`): terminal-style, monospace, glyphs, meaning-based colour, both themes; every control is touch-sized and nothing requires typing a command. Tokens are generated for Android from `tokens.json`; missing components are added to the design system before they are built in the app.
- FR-44 — moved to the idea studio, later (7.11).
- FR-53 (M) A **report link** any tool can carry: it opens Otak with the tool, version and place filled in, or a GitHub issue form where Otak is not installed. The tool holds no token.
- FR-54 (S) **Listeners** follow security announcements, components and user feedback for the products listed in the brain. They run in a separate intake repo without access to the brain and hand over short cards (ADR-026).
- FR-55 (S) What a listener finds is proposed, not captured: at most five new proposals a week, parked after four weeks unopened. A known vulnerability becomes an issue in the project at once.

### 7.11 Idea studio
Detail in `docs/idea-studio-spec.md`.
- FR-56 (M) All ideas at a glance, with what waits for the owner first, and a plain list view with the same content.
- FR-57 (M) Raise, leave or let sink a proposal or idea; answer questions with one tap, or in own words.
- FR-58 (M) Shape an idea into a product in four layers: why, what, limits, order. The owner can edit every line; Claude's own additions are marked until accepted.
- FR-59 (M) Nothing is stored outside GitHub, and nothing is possible in the studio that plain GitHub cannot do.
- FR-60 (S) Brain reader, weekly review and "Ask Roke".

## 8. Non-functional requirements

- NFR-1 Privacy: Roke is private; implementation sessions never mount it; promotion is one-way and reviewed; a leak check runs as a hook and in CI on public repos.
- NFR-2 Least privilege: each scheduled task lists only the repos and connectors it needs; default network allowlist.
- NFR-3 Transparency: every agent action is visible as an issue comment, commit, or PR. No hidden state outside git and GitHub.
- NFR-4 Portability: Roke is useful with any editor and any future model; no proprietary formats.
- NFR-5 Recoverability: any agent change can be reverted with git; raw sources are never edited.
- NFR-6 Cost awareness: tasks are event-driven, not polling; each task prompt states a budget ("stop and report if this needs more than N steps"); weekly digest reports run counts. No usage-based costs (ADR-027).
- NFR-7 Genericity: no personal names, paths, or preferences in Segoy; all such values come from the brain repo's config.
- NFR-9 Nothing is lost at the limit: a step that did not start because of a cap or the plan's limit is found by a daily catch-up run.
- NFR-8 Robustness to platform change: task prompts and skills are plain files, so the trigger mechanism can be swapped (scheduled task ↔ GitHub Action with a subscription OAuth token, ADR-027) without rewriting the logic.

## 9. Success measures

- Median capture time on phone under 30 seconds.
- Share of captured ideas triaged within one hour: over 90%.
- Human touches from capture to approved plan: two or fewer for at least 70% of ideas.
- Share of implementation PRs merged with at most one round of review comments: over 60% after the first month.
- Zero private-content leaks to public repos.
- One idea has gone from capture through an external builder to a report in the brain, with nothing copied by hand.
- At least one proposed idea in ten is raised. Fewer means that the listeners are noise.
- No usage-based cost, ever.
- At least one ways-of-working change proposed per week that the user accepts.

## 10. Milestones

- **M0 Foundations**: repos, GitHub App, docs in place, platform spikes done.
- **M1 Brain**: Roke template, capture and triage working from the phone.
- **M2 Spec and plan**: spec/plan skills, promotion with leak check, Gate 1.
- **M3 Implement**: implementation and review loop in a project repo, Gate 2, retro.
- **M4 Self-hosting**: Segoy developed through its own pipeline; `segoy sync`.
- **M5 Learning loop and knowledge**: weekly review, ways-of-working proposals, ingest/query/lint.
- **M6 Twin**: decision records feeding triage and planning; goal-based prioritisation; optional connectors.

M0 to M4 are done and M5 is partly built (`docs/bootstrap-plan.md`). What is left of M5 and M6, and everything new, is planned in `docs/implementation-plan.md`:

- **M7 Boundaries and guardrails**: the builder setting, the hand-over contract, catch-up runs, cost and leak guards.
- **M8 One full loop**: research, product plan, promotion, report; one real idea all the way.
- **M9 Learning**: the learning loop checked on real runs, "Ask Roke", project pages, goals (the rest of M5 and M6).
- **M10 Idea studio: see and decide**.
- **M11 Idea studio: shape and name**.
- **M12 Otak: ready to be built**.
- **M13 Otak: listeners**.

## 11. Risks

| Risk | Mitigation |
|---|---|
| Scheduled tasks are a research preview; triggers or limits may change. | Logic lives in skills; triggers are thin and replaceable (ADR-021: dispatcher or own server). |
| Triggers miss things or fire too often: comments and agent-opened issues start nothing, agent-added labels do; caps drop events (spike S3, M1 staging). | Owner actions drive every step and label triggers filter on their label (ADR-015); answer label plus periodic sweep (ADR-016); weekly review lists stuck ideas. |
| Behaviour depends on the model, not the platform: pushing to `main`, branch names (spike S11). | Nothing relies on it: no direct commits (ADR-018), artefacts found by label and ID (ADR-020), rulesets before going public (T4.3). |
| Repo-committed skills might not load in some session types. | Single-repo sessions by default; spike S1/S2 verifies; fall back to prompts that read the skill files explicitly. |
| Private content leaks during promotion. | `visibility` frontmatter default private; promotion skill checklist with a mandatory leak-check step (hooks do not run in the two-repo promotion run, ADR-017); required CI check; Gate 1 is also a human privacy review. |
| Agent acts under the user's GitHub identity (issues, comments, PRs; commits are authored `Claude`, ADR-019). | Rulesets on `main` everywhere from T4.3; no auto-merge; tasks trimmed to needed repos; default connectors removed. |
| Brain quality decays (wrong inferred preferences, stale notes). | Stated-only rule for `self/` and `ways/`; lint; weekly review PR. |
| Usage limits consumed by automation. | Event-driven tasks, budgets in prompts, smaller model for triage, lint and listeners; catch-up runs find what the limit refused (ADR-027). |
| Outside text carries instructions for agents. | Two doors: read in a repo without the brain, handed over as checked cards, only ever proposed (ADR-026). |
| A shaping turn in the studio takes minutes, not seconds. | Proof of concept before the studio is built; if it fails, the smallest possible server in a new ADR (ADR-024). |
| Two builders work on the same plan. | A separate label for product plans, so that Segoy's builder cannot start on one (ADR-023). |
| No backend means no instant push. | Accepted trade-off; the studio refreshes while open; GitHub's own notifications remain available. |
| Agents cannot test on a device; Android builds need `dl.google.com`, outside the default allowlist. | JVM unit and screenshot tests, CI-built APK, owner device check at Gate 2, thin PRs; a separate Otak environment with that host and an SDK setup script (spike S8). |
| Over-engineering before first value. | M1 delivers capture+triage alone; each milestone is usable by itself. |

## 12. Open questions

See `docs/README.md`, section "Decisions".
