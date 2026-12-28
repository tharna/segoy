# Segoy — Implementation plan

> **Roke** is the author's own brain repo (private). These docs use it as the worked example; read it as "your brain", the private repo you create from `kit/brain`.

Version 1.0, 2026-12-28. What is being built from here on. What came before (M0 to M5) is in [`bootstrap-plan.md`](bootstrap-plan.md). What Segoy should be is in [`prd.md`](prd.md), and why in [`adr/`](adr/README.md), ADR-023 to ADR-027.

## Where it starts from

| | State on 2026-12-28 |
|---|---|
| Capture, triage, questions, spec | Works, used on real ideas |
| Technical plan, Gate 1, Segoy's own builder, Gate 2, retro | Works, used on Segoy itself |
| Sync of the kit into other repos | Works |
| Weekly review, ingest, lint | Built and running on their schedules; results not yet checked against the documents |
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

**Done when:** A project can be set to an external builder, a product plan in the new format passes all checks, and Segoy's own builder cannot start on one.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/1)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#54](https://github.com/tharna/segoy/issues/54) | Add the builder setting and the product plan format | M | — |
| [#55](https://github.com/tharna/segoy/issues/55) | Follow an idea through an external builder | S | [#54](https://github.com/tharna/segoy/issues/54) |
| [#56](https://github.com/tharna/segoy/issues/56) | Find work that never started | M | — |
| [#57](https://github.com/tharna/segoy/issues/57) | Keep every run on the subscription | S | — |
| [#58](https://github.com/tharna/segoy/issues/58) | Make the commit leak check fail closed | S | — |

### M8 One full loop

One real idea goes from a sentence to working software through an external builder, and what was learned comes back to the brain.

**Done when:** The loop has run once with a real idea, with nothing copied or retold by hand.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/2)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#59](https://github.com/tharna/segoy/issues/59) | Research an idea before it is specified | M | — |
| [#60](https://github.com/tharna/segoy/issues/60) | Write a product plan instead of a technical plan | M | [#54](https://github.com/tharna/segoy/issues/54), [#59](https://github.com/tharna/segoy/issues/59) |
| [#61](https://github.com/tharna/segoy/issues/61) | Hand the product plan to the builder | S | [#54](https://github.com/tharna/segoy/issues/54), [#60](https://github.com/tharna/segoy/issues/60) |
| [#62](https://github.com/tharna/segoy/issues/62) | Take in reports from an external builder | S | [#54](https://github.com/tharna/segoy/issues/54) |
| [#63](https://github.com/tharna/segoy/issues/63) | Run one real idea all the way | M | [#55](https://github.com/tharna/segoy/issues/55), [#56](https://github.com/tharna/segoy/issues/56), [#57](https://github.com/tharna/segoy/issues/57), [#61](https://github.com/tharna/segoy/issues/61), [#62](https://github.com/tharna/segoy/issues/62) |

### M9 Learning

The brain learns by itself: weekly review, knowledge and lint do what they promise, it knows what has been built, and it can be asked. The rest of M5 and M6.

**Done when:** Two weekly reviews in a row each contain at least one change to the ways of working that the owner accepts.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/3)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#64](https://github.com/tharna/segoy/issues/64) | Check the weekly review, ingest and lint on real runs | S | — |
| [#65](https://github.com/tharna/segoy/issues/65) | Keep a page for what each project is now | S | [#62](https://github.com/tharna/segoy/issues/62), [#64](https://github.com/tharna/segoy/issues/64) |
| [#66](https://github.com/tharna/segoy/issues/66) | Ask the brain a question | S | [#64](https://github.com/tharna/segoy/issues/64) |
| [#67](https://github.com/tharna/segoy/issues/67) | Measure how often the brain answers instead of the owner | S | [#64](https://github.com/tharna/segoy/issues/64) |
| [#68](https://github.com/tharna/segoy/issues/68) | Suggest what to do next from the owner's goals | S | [#64](https://github.com/tharna/segoy/issues/64), [#65](https://github.com/tharna/segoy/issues/65) |

### M10 Idea studio: see and decide

The owner sees all ideas in one place, and answers and decides there.

**Done when:** For a week the owner answers questions and decides on ideas in the studio, without needing GitHub for it.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/4)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#69](https://github.com/tharna/segoy/issues/69) | Prove that shaping an idea in turns is quick enough | S | — |
| [#70](https://github.com/tharna/segoy/issues/70) | Add the sea to the design system | M | [#69](https://github.com/tharna/segoy/issues/69) |
| [#71](https://github.com/tharna/segoy/issues/71) | Show all ideas in the studio | M | [#69](https://github.com/tharna/segoy/issues/69), [#70](https://github.com/tharna/segoy/issues/70) |
| [#72](https://github.com/tharna/segoy/issues/72) | Raise, leave, let sink and answer in the studio | M | [#71](https://github.com/tharna/segoy/issues/71) |

### M11 Idea studio: shape and name

An idea is shaped into a product in the studio, and naming it hands it to the builder.

**Done when:** A product plan has been shaped, named and handed over from the studio alone, once on a computer and once on a phone.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/5)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#73](https://github.com/tharna/segoy/issues/73) | Shape an idea in four layers | L | [#72](https://github.com/tharna/segoy/issues/72), [#60](https://github.com/tharna/segoy/issues/60) |
| [#74](https://github.com/tharna/segoy/issues/74) | Approve a product by giving it its name | M | [#73](https://github.com/tharna/segoy/issues/73), [#61](https://github.com/tharna/segoy/issues/61) |
| [#75](https://github.com/tharna/segoy/issues/75) | Make the studio work for thumbs, keyboards and screen readers | M | [#72](https://github.com/tharna/segoy/issues/72) |

### M12 Otak: ready to be built

Everything Otak needs from Segoy is in place, and its own product plan is handed over.

**Done when:** The product plan of the Otak app is approved, and one tool has a working report link.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/6)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#76](https://github.com/tharna/segoy/issues/76) | Recognise bug reports and hidden ideas | M | — |
| [#77](https://github.com/tharna/segoy/issues/77) | Define the report link | S | — |
| [#78](https://github.com/tharna/segoy/issues/78) | Add Otak's listening eyes to the design system | S | — |
| [#79](https://github.com/tharna/segoy/issues/79) | Hand over the product plan of the Otak app | S | [#63](https://github.com/tharna/segoy/issues/63), [#76](https://github.com/tharna/segoy/issues/76), [#77](https://github.com/tharna/segoy/issues/77), [#78](https://github.com/tharna/segoy/issues/78) |

### M13 Otak: the listeners

Ideas also come to the owner: from security announcements, components and users.

**Done when:** Listeners have run for four weeks, at least one proposal was raised, and no outside text reached a session with the brain.

[Milestone on GitHub](https://github.com/tharna/segoy/milestone/7)

| Issue | What | Size | Waits for |
|---|---|---|---|
| [#80](https://github.com/tharna/segoy/issues/80) | Create the intake, where outside text is read | M | [#65](https://github.com/tharna/segoy/issues/65) |
| [#81](https://github.com/tharna/segoy/issues/81) | Propose ideas from cards | M | [#80](https://github.com/tharna/segoy/issues/80), [#68](https://github.com/tharna/segoy/issues/68) |
| [#82](https://github.com/tharna/segoy/issues/82) | Listen for security announcements | S | [#80](https://github.com/tharna/segoy/issues/80) |
| [#83](https://github.com/tharna/segoy/issues/83) | Follow the components in use | S | [#81](https://github.com/tharna/segoy/issues/81) |
| [#84](https://github.com/tharna/segoy/issues/84) | Listen to users | S | [#81](https://github.com/tharna/segoy/issues/81) |
| [#85](https://github.com/tharna/segoy/issues/85) | Show proposals in the studio | S | [#81](https://github.com/tharna/segoy/issues/81), [#72](https://github.com/tharna/segoy/issues/72) |

Size: S is up to a day of agent work, M a few days, L more (split it).

## What the owner does by hand

Agents cannot do these. Each is also in its issue under *Steps for the owner*.

- [#55](https://github.com/tharna/segoy/issues/55): After the merge: run `kit-sync`, and change the filters of the existing gate-sync tasks.
- [#56](https://github.com/tharna/segoy/issues/56): After the merge: add the daily schedule to the existing tasks.
- [#57](https://github.com/tharna/segoy/issues/57): Check once that usage credits are off, and that no cloud environment has an API key.
- [#63](https://github.com/tharna/segoy/issues/63): Choose the idea, approve the plan, and set `builder: external` in the project.
- [#63](https://github.com/tharna/segoy/issues/63): The builder must be able to read `product.md` and write a report. That is work in the builder, not here.
- [#64](https://github.com/tharna/segoy/issues/64): Add the first notes under `knowledge/raw/`, and give the agent access to the brain for this issue, or do the check in a session on the brain.
- [#69](https://github.com/tharna/segoy/issues/69): Make a fine-grained token for the brain and one project, and try the page on your phone.
- [#70](https://github.com/tharna/segoy/issues/70): Look at the preview and approve it before the next issue starts.
- [#75](https://github.com/tharna/segoy/issues/75): Use it on your own phone for a day.
- [#77](https://github.com/tharna/segoy/issues/77): Choose the first tool to get the link.
- [#78](https://github.com/tharna/segoy/issues/78): Look at the preview and approve it.
- [#79](https://github.com/tharna/segoy/issues/79): Set `builder` in the app's repo, and approve the plan.
- [#79](https://github.com/tharna/segoy/issues/79): Prepare the cloud environment with the Android SDK, and accept its licence yourself.
- [#80](https://github.com/tharna/segoy/issues/80): Create the private intake repo and install the Claude GitHub App on it.
- [#82](https://github.com/tharna/segoy/issues/82): Turn on Dependabot alerts where they are missing.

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
