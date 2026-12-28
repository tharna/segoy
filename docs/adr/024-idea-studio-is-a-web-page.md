---
id: ADR-024
title: The idea studio is a web page over GitHub
state: accepted
created: 2026-12-28
---
# ADR-024: The idea studio is a web page over GitHub

## Context
Shaping an idea into a product needs more than issue comments: seeing all ideas at once, comparing them, going back and forth on one of them. The PRD had ruled out web apps and any hosted backend (goal 7 and the non-goals). The reasons were cost, upkeep, and no third party holding a token for a private brain. Those reasons still hold.

## Decision
- Segoy gets an **idea studio**: a web page that works on a computer and a phone. Spec: `../idea-studio-spec.md`. Code: `studio/` in this repo.
- It starts as **static files**. It talks to the GitHub API from the browser with the owner's own token, limited to the brain and the project repos. No server, no database: GitHub stays the only store, and everything the studio does can also be done on GitHub.
- Work for Claude starts the way it does today: the owner's action in the studio is an owner action on GitHub, and starts the same scheduled tasks on the subscription. The studio never calls a model itself and holds no API key.
- Whether a conversation feels quick enough this way is the riskiest assumption, so a **proof of concept comes first**. If it fails, the smallest possible server is considered (ADR-021, option B), in a new ADR, still on a free plan.
- Goal 7 changes from "zero hosted infrastructure" to "nothing to run or pay for beyond GitHub and the Claude subscription".

## Consequences
- Inbox, gates and status leave the Otak app (ADR-025) and get a home in the studio, as far as they concern ideas.
- A page that holds a token for the brain must be strict: no third-party scripts, a tight Content-Security-Policy, all text from GitHub shown as text and never as HTML, sign-out that clears the token.
- The studio is generic like the rest of Segoy. It names no owner, repo or brain; it asks for them once and keeps them in the browser.

## Revisit when
The proof of concept shows turns that are too slow, or a token in the browser proves unacceptable.
