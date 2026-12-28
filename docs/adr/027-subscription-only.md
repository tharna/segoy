---
id: ADR-027
title: Runs are paid by the subscription only
state: accepted
created: 2026-12-28
---
# ADR-027: Runs are paid by the subscription only

## Context
Segoy's runs draw on the owner's Claude subscription. The documentation for scheduled tasks (checked 2026-12-28) says that a run over the subscription's limit is refused until the window resets, unless usage credits are on, in which case it continues at a metered price. GitHub events above the hourly caps are dropped. An API key (`ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` or `apiKeyHelper`) takes precedence over the subscription in the CLI, the Agent SDK and GitHub Actions. [Cloud sessions](https://code.claude.com/docs/en/authentication) ignore all three and always use the subscription, so in scheduled tasks the open cost is usage credits; keys matter for runs outside the cloud.

So one setting or one forgotten key can turn a fixed cost into an open one, and staying within the limit means that some events are lost.

## Decision
- The subscription's own limit is the spending cap. **No usage-based costs**: usage credits stay off, and no Segoy environment, repo or task holds an Anthropic API key.
- Segoy never needs a model that requires usage credits on the owner's plan.
- Every step that an event starts can also be found again without the event. Each event task has a daily catch-up run beside its GitHub trigger, which looks for work that should have started and did not.
- Listeners run at quiet hours, seldom, and on a small model, so that work the owner started finds room. (A run cannot see how much of the limit is left.)

## Consequences
- After a busy day a step may start hours late, or the next day. That is accepted.
- The weekly review reports runs per task, so the owner can see what uses the limit.

## Revisit when
The limit regularly blocks work the owner started.
