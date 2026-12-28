---
id: ADR-023
title: Segoy ends at the product plan; who builds is a setting
state: accepted
created: 2026-12-28
---
# ADR-023: Segoy ends at the product plan; who builds is a setting

## Context
Segoy was designed to carry an idea all the way to a merged pull request. In practice, turning a plan into work and running the agents that do it is a job of its own: a queue, limits, several agents at once, tests, reviews, releases. Some owners already have a tool for that. Running both on the same repo builds everything twice, because merging a `segoy:plan` PR starts Segoy's own `project-implement` task.

One plan also tried to answer two questions: *what should this be* (the owner's to answer) and *how is it built* (best answered in the repo, close to the code, just before the work).

## Decision
- Segoy's own job is to **turn words into products**: refine an idea, research it, help the owner shape it, and hand over a **product plan**.
- There are three plans, each written where it is best known:

  | Plan | Answers | Written by | Approved by |
  |---|---|---|---|
  | Product plan | Why, for whom, what, limits, in which order | Segoy, with the owner | Merging the `segoy:product` PR |
  | Project plan | Which pieces of work, what waits for what | The builder | The owner, in the builder |
  | Implementation plan | How one piece is built | The builder's agent | Optional, in the builder |

- Each project repo says who builds, in `.segoy/config.yml`: `builder: segoy` (default, today's behaviour) or `builder: external`.
- With `builder: external`, promotion opens a PR labelled **`segoy:product`** that adds `docs/specs/<id>-<slug>/product.md`. It never uses `segoy:plan`, so Segoy's own build task cannot start by mistake, even if it was left switched on.
- The contract with an external builder is only files, labels and `segoy` blocks in the project repo. Segoy does not call it and does not know which one it is.
- The builder reports back with a `segoy:retro` PR (`docs/retros/`), as Segoy's own builder does. Segoy collects the reports; the builder never gets access to the brain.

## Consequences
- Segoy's own builder (`segoy-implement`, `segoy-retro`) stays for people who have no other. It gets fixes, not new features. Plans of several PRs (FR-21) are left to external builders.
- ADR-007 (Gate 1 = spec and plan in one PR) holds for `builder: segoy`. For `builder: external`, Gate 1 is the product plan, and Gate 2 happens in the builder.
- ADR-008 (building sessions never see the brain) holds for every builder.

## Revisit when
Nobody uses Segoy's own builder any more, or two external builders need different contracts.
