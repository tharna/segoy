---
id: ADR-025
title: Otak listens; it does not control
state: accepted
created: 2026-12-28
---
# ADR-025: Otak listens; it does not control

## Context
Otak was specified as the one place on the phone for everything: capture, questions, plan and PR approvals, status, activity, brain reader. That made it a control plane, which the idea studio (ADR-024) and the builder (ADR-023) each do better for their own part. It also pushed the one thing only Otak can do, catching an idea wherever it turns up, to the side.

## Decision
- **Otak is the capture side of Segoy, and nothing else.** It takes in ideas, bug reports and improvement ideas, and infers ideas from everyday requests.
- It has three parts: the **Android app** (the owner's own words), the **report link** (capture from inside other tools), and the **listeners** (scheduled tasks that follow security announcements, components and user feedback).
- What Otak hears from others is only ever *proposed*. The owner decides whether it becomes an idea.
- Questions, approvals, status, the activity feed, the brain reader and "Ask Roke" are not part of Otak. Ideas and their questions belong to the studio, building to the builder. GitHub mobile keeps working for all of it.
- **No reminders.** Otak and Segoy never remind the owner of anything. When a request is really a need for a reminder and no tool the owner uses covers it, it becomes an idea for such a tool.

## Consequences
- The app's token needs far less: issues in the brain repo. It never merges, so it needs no biometric gate for merging.
- FR-37, FR-38, FR-39, FR-41 and FR-44 leave Otak. Milestones O2, O3 and O5 are dropped from it.
- ADR-010, ADR-011 and ADR-014 still hold for the app.
- The protocol's `question`, `plan`, `impl`, `run` and `review` blocks stay: the studio reads them.

## Revisit when
The owner finds that answering a question on the phone needs the app rather than the studio.
