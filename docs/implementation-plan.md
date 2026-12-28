# Segoy — Implementation plan

> **Roke** is the author's own brain repo (private). These docs use it as the worked example; read it as "your brain", the private repo you create from `kit/brain`.

Version 1.0, 2026-12-28. What is being built from here on. What came before (M0 to M5) is in [`bootstrap-plan.md`](bootstrap-plan.md). What Segoy should be is in [`prd.md`](prd.md), and why in [`adr/`](adr/README.md), ADR-023 to ADR-027.

## Where it starts from

| | State on 2026-12-28 |
|---|---|
| Capture, triage, questions, spec | Works, used on real ideas |
| Technical plan, Gate 1, Segoy's own builder, Gate 2, retro | Works, used on Segoy itself |
| Sync of the kit into other repos | Works |
| Weekly review, ingest, lint | Built, never run on a real brain |
| Asking the brain, project pages | Not built |
| Product plan for an external builder, reports from it | Not built |
| Idea studio | Mockups only |
| Otak | Mockups, an empty app repo, and its design tokens |

## The order, and why

1. **Boundaries first (M7).** Once two tools can build, it has to be clear who does. The same goes for what may cost money and what happens at the usage limit.
2. **Then one full loop (M8), without any new interface.** It works on plain GitHub, and it shows whether the hand-over is right before a studio is built on top of it.
3. **Then learning (M9).** Listeners and the studio both need a brain that knows what exists.
4. **The studio (M10, M11)** starts with a proof of its riskiest assumption: that shaping in turns is quick enough when each turn is a new cloud session. If it is not, the approach changes before the rest is built.
5. **Otak last (M12, M13).** Capture works today from GitHub mobile, so the app is a comfort. Listeners come at the very end: they bring in outside text, and more ideas help only once ideas are easy to decide on.

Some things do not need to wait: *Recognise bug reports and hidden ideas*, *Define the report link* and *Add Otak's listening eyes to the design system* depend on nothing, and M9 can run beside M10.

## Milestones

### M7 Boundaries and guardrails

Everyone knows who builds, nothing is built twice, nothing is lost at the usage limit, and nothing costs extra.

**Done when:** A project set to an external builder gets its plan as a `segoy:product` PR format that passes all checks, and Segoy's own builder cannot start on it.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Add the builder setting and the product plan format | M | — |
| — | Follow an idea through an external builder | S | Add the builder setting and the product plan format |
| — | Find work that never started | M | — |
| — | Keep every run on the subscription | S | — |
| — | Make the commit leak check fail closed | S | — |

### M8 One full loop

One real idea goes from a sentence to working software through an external builder, and what was learned comes back to the brain.

**Done when:** The loop has run once with a real idea, with nothing copied or retold by hand.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Research an idea before it is specified | M | — |
| — | Write a product plan instead of a technical plan | M | Add the builder setting and the product plan format, Research an idea before it is specified |
| — | Hand the product plan to the builder | S | Add the builder setting and the product plan format, Write a product plan instead of a technical plan |
| — | Take in reports from an external builder | S | Add the builder setting and the product plan format |
| — | Run one real idea all the way | M | Follow an idea through an external builder, Find work that never started, Keep every run on the subscription, Hand the product plan to the builder, Take in reports from an external builder |

### M9 Learning

The brain learns by itself: weekly review, knowledge and lint run live, it knows what has been built, and it can be asked. The rest of M5 and M6.

**Done when:** Two weekly reviews in a row each contain at least one change to the ways of working that the owner accepts.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Run the weekly review, ingest and lint live | S | — |
| — | Keep a page for what each project is now | S | Take in reports from an external builder, Run the weekly review, ingest and lint live |
| — | Ask the brain a question | S | Run the weekly review, ingest and lint live |
| — | Measure how often the brain answers instead of the owner | S | Run the weekly review, ingest and lint live |
| — | Suggest what to do next from the owner's goals | S | Run the weekly review, ingest and lint live, Keep a page for what each project is now |

### M10 Idea studio: see and decide

The owner sees all ideas in one place, and answers and decides there.

**Done when:** For a week the owner answers questions and decides on ideas in the studio, without needing GitHub for it.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Prove that shaping an idea in turns is quick enough | S | — |
| — | Add the sea to the design system | M | Prove that shaping an idea in turns is quick enough |
| — | Show all ideas in the studio | M | Prove that shaping an idea in turns is quick enough, Add the sea to the design system |
| — | Raise, leave, let sink and answer in the studio | M | Show all ideas in the studio |

### M11 Idea studio: shape and name

An idea is shaped into a product in the studio, and naming it hands it to the builder.

**Done when:** A product plan has been shaped, named and handed over from the studio alone, once on a computer and once on a phone.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Shape an idea in four layers | L | Raise, leave, let sink and answer in the studio, Write a product plan instead of a technical plan |
| — | Approve a product by giving it its name | M | Shape an idea in four layers, Hand the product plan to the builder |
| — | Make the studio work for thumbs, keyboards and screen readers | M | Raise, leave, let sink and answer in the studio |

### M12 Otak: ready to be built

Everything Otak needs from Segoy is in place, and its own product plan is handed over.

**Done when:** The product plan of the Otak app is approved, and one tool has a working report link.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Recognise bug reports and hidden ideas | M | — |
| — | Define the report link | S | — |
| — | Add Otak's listening eyes to the design system | S | — |
| — | Hand over the product plan of the Otak app | S | Run one real idea all the way, Recognise bug reports and hidden ideas, Define the report link, Add Otak's listening eyes to the design system |

### M13 Otak: the listeners

Ideas also come to the owner: from security announcements, components and users.

**Done when:** Listeners have run for four weeks, at least one proposal was raised, and no outside text reached a session with the brain.

| Issue | What | Size | Waits for |
|---|---|---|---|
| — | Create the intake, where outside text is read | M | Keep a page for what each project is now |
| — | Propose ideas from cards | M | Create the intake, where outside text is read, Suggest what to do next from the owner's goals |
| — | Listen for security announcements | S | Create the intake, where outside text is read |
| — | Follow the components in use | S | Propose ideas from cards |
| — | Listen to users | S | Propose ideas from cards |
| — | Show proposals in the studio | S | Propose ideas from cards, Raise, leave, let sink and answer in the studio |

Size: S is up to a day of agent work, M a few days, L more (split it).

## What the owner does by hand

Agents cannot do these. Each is also in its issue under *Steps for the owner*.

- Follow an idea through an external builder: After the merge: run `kit-sync`, and change the filters of the existing gate-sync tasks.
- Find work that never started: After the merge: add the daily schedule to the existing tasks.
- Keep every run on the subscription: Check once that usage credits are off, and that no cloud environment has an API key.
- Run one real idea all the way: Choose the idea, approve the plan, and set `builder: external` in the project.
- Run one real idea all the way: The builder must be able to read `product.md` and write a report. That is work in the builder, not here.
- Run the weekly review, ingest and lint live: Run `segoy sync` in the brain, create the three tasks, and add the first notes under `knowledge/raw/`.
- Prove that shaping an idea in turns is quick enough: Make a fine-grained token for the brain and one project, and try the page on your phone.
- Add the sea to the design system: Look at the preview and approve it before the next issue starts.
- Make the studio work for thumbs, keyboards and screen readers: Use it on your own phone for a day.
- Define the report link: Choose the first tool to get the link.
- Add Otak's listening eyes to the design system: Look at the preview and approve it.
- Hand over the product plan of the Otak app: Set `builder` in the app's repo, and approve the plan.
- Hand over the product plan of the Otak app: Prepare the cloud environment with the Android SDK, and accept its licence yourself.
- Create the intake, where outside text is read: Create the private intake repo and install the Claude GitHub App on it.
- Listen for security announcements: Turn on Dependabot alerts where they are missing.

## How the work is done

- **Issues are the record.** This document holds the order and the reasons; what is open and closed is on GitHub. It is updated when a milestone ends or the plan changes, not for every issue.
- **One issue, one PR**, unless the issue says otherwise. The plan for it comes first (`CLAUDE.md`, rule 3), as a comment on the issue or in a draft PR.
- **Every change to `kit/`** has a fixture or a dry run, a changelog line and, if repos need more than a sync, a migration note.
- **Dry runs are not proof.** A milestone ends when its *Done when* was seen on a real brain and project.
- **New ideas** for Segoy still go through the brain. They become issues here when they are approved.
- **An issue may be built by any builder**, Segoy's own or an external one. The labels `segoy:*` and `answered` are for Segoy's tasks and are not put on these issues.

## Not planned

- **Calendar and e-mail** as sources for the brain (T6.3). To be decided after M9, with a privacy review.
- **The kit as a plugin** (FR-35, T6.4). When somebody asks for it.
- **Plans of several PRs in Segoy's own builder** (FR-21). Left to external builders.
- **A server.** Only if the studio's proof of concept shows that it is needed, and with a new ADR.
- **The external builder's side of the contract.** It belongs in that builder's own repo. M8 cannot end without it.

## Risks

| Risk | Shows in | Then |
|---|---|---|
| A turn in the studio takes too long | The proof of concept at the start of M10 | Fewer, larger turns, or the smallest possible server (ADR-021, option B) |
| The usage limit is too small for Segoy and a builder together | *Run one real idea all the way* | Smaller models, fewer schedules, listeners weekly instead of daily |
| Scheduled tasks change; they are a research preview | Any task | Logic stays in skills, triggers stay thin (ADR-021) |
| Proposals are noise | The weekly digest | A listener that is never raised suggests turning itself off |
| The product plan is too thin or too thick for the builder | *Run one real idea all the way* | Change the format while only one project uses it |
