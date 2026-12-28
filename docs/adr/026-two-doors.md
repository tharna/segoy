---
id: ADR-026
title: The owner's words and other people's come in through different doors
state: accepted
created: 2026-12-28
---
# ADR-026: The owner's words and other people's come in through different doors

## Context
Listeners (ADR-025) read text that anyone may have written: reviews, issues by strangers, release notes, news. Such text can hold instructions meant for the agent that reads it. A session in the brain can read everything private the owner has. The two must not meet in one session.

## Decision
- **Front door:** what the owner says goes straight to the brain as an issue.
- **Side door:** what others wrote goes to a separate private repo, the **intake**. It never goes to the brain as raw text.
- A listener runs in the intake only. It has no brain, no project write access and no connectors beyond its sources.
- It turns what it reads into short **cards**: what happened, which product it concerns, why it matters, one source link. A card is plain text with fixed fields and length limits, and quotes nothing longer than a line.
- A script, not a model, checks each card's form before Segoy reads it. Segoy reads cards only and treats them as data.
- Two things skip the proposal step because they are not a matter of taste: a **known vulnerability** in a component a project uses, and a **bug the owner reported**. They become issues in the project repo directly. An issue is still only text: nothing is built from it until the owner approves it in the builder.
- Everything else becomes a proposed idea (`state:proposed`): at most five new ones a week, and one that nobody opened for four weeks is parked.

## Consequences
- One more private repo to create, and one more set of tasks. Someone who wants no listeners needs neither.
- A card can still mislead. The defence is that it can only lead to a proposal the owner reads, with the source one tap away.

## Revisit when
The platform can isolate a reading step inside a session well enough to drop the extra repo.
