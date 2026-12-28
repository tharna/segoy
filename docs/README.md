# Segoy design docs

Start here. These documents describe Segoy (this repo), the brain template (the author's own brain is the private Roke repo; wherever these docs say Roke, read "your brain"), and Otak, which captures ideas for it.

| File | What it is |
|---|---|
| `../CLAUDE.md` | Standing instructions for agents working in this repo |
| `prd.md` | What Segoy is, requirements, milestones, risks |
| `architecture.md` | Repos, trigger map, privacy boundary, agent–app protocol, ADRs, spikes |
| `brain-design.md` | Brain template: layout, file contracts, skills, twin |
| `workflows.md` | Step-by-step flows and state machine |
| `idea-studio-spec.md` | The idea studio, where ideas are shaped into products |
| `otak-app-spec.md` | Otak: the capture app, the report link, the listeners |
| `implementation-plan.md` | **What is being built now**: milestones M7–M13, each with GitHub issues |
| `bootstrap-plan.md` | History: milestones M0–M5 |
| `research-brief.md` | Research findings and sources behind the design |
| `../design-system/` | The Segoy design system used by every Segoy UI |

## The design in short

1. Capture = a GitHub issue in the private Roke repo, from GitHub mobile now and from Otak, the Android app, once it exists.
2. A scheduled task with a GitHub trigger starts a Claude Code cloud session that triages it.
3. Agents consult Roke (ways of working, past decisions, personal context) before asking you anything.
4. Spec is a PR in Roke. Plan + shareable spec are **promoted** as a PR into the target project repo.
5. Merging that PR is Gate 1 (plan approval) and doubles as a privacy review.
6. The merge triggers implementation in the project repo, which never sees Roke.
7. The implementation PR is Gate 2. Nothing auto-merges.
8. Retros and your gate decisions flow back to Roke in a weekly review PR that proposes changes to your ways of working.
9. Segoy itself is files: skills, agents, hooks, templates, task prompts, a shell script. They are vendored into each repo.
10. Segoy is project number one and is developed through its own pipeline from milestone M4.
11. Skills add small JSON blocks to their comments and PRs, so that the idea studio, Otak and other readers never parse prose. The design system in this repo gives them all one look.

### Where it is going (decided 2026-12-28, being built)

- **Otak listens**: to you, to your tools, to your users and to the world. It captures and proposes, and does nothing else (ADR-025, ADR-026).
- **Segoy turns words into products**: it refines and researches, and you shape the result in the **idea studio**, a web page over GitHub (ADR-024). The result is a product plan.
- **A builder makes it real**: an external one if you have it, otherwise Segoy's own (ADR-023). Points 5 to 7 above describe Segoy's own.
- **Roke remembers**: builders report back in the project repo, and Segoy files it.
- It all runs on your Claude subscription, with no other cost (ADR-027).

## Decisions

Resolved 2026-11-14. Values that differ per user live in the brain's `.segoy/config.yml`; this table records what Segoy is designed and tested for.

| # | Question | Decision |
|---|---|---|
| 1 | Which Claude plan? (affects usage headroom and whether Projects beta is available) | Must work on Pro; Max optional. Projects not required. Spike S7 measures headroom on Pro |
| 2 | Licence for Segoy | MIT (already in the repo) |
| 3 | Segoy public from day one, or private until M4? | Private until the M4 public-readiness pass |
| 4 | Language for notes agents write in Roke | Configurable: captures kept verbatim in `capture_language`, agent notes written in `notes_language` with the original kept alongside (`keep_original`). See `brain-design.md` §7 |
| 5 | May triage commit new idea files straight to Roke `main`, or must everything be a PR? | Everything is a PR; triage writes no files (ADR-018, after spike S11) |
| 6 | Script language | POSIX shell + `gh` + `jq`; revisit if it gets complicated |
| 7 | Do you want Obsidian (or similar) as a reader for Roke on phone/desktop? | Optional; design does not depend on it |
| 8 | Personal context connectors (calendar, email) | Deferred to M6, read-only, after a privacy review |
| 9 | Should Roke be created from a GitHub template repo, or by running `segoy init brain` in an empty repo? | `segoy init brain` |
| 10 | Is using your own GitHub identity for agent commits acceptable, or do you want a separate bot account later? | Issues, comments and PRs appear as the owner; commits keep the `Claude` author (ADR-019). Rulesets deferred to T4.3 |

Otak-specific: the app captures and never merges (ADR-025, replacing an earlier decision); photo capture is deferred; it follows the Segoy design system; minimum Android 10, English UI, distribution as an APK from GitHub Releases.

## Things that could be researched further

- Android specifics for Otak: screenshot-testing library choice, on-device speech and text-extraction quality for Finnish, updater options for sideloaded APKs.
- Spec Kit compatibility layer, if you want to use other agents alongside Claude Code.
- Local/desktop runs for sensitive work (Remote Control, desktop scheduled tasks).
- Search layer for Roke once index files stop scaling.
- Evaluation harness: replay past ideas through changed skills and compare outputs.
- Cost model: usage per pipeline run on your plan, and which steps can use a smaller model.

## Caveats

- Scheduled tasks are a research preview and Projects are a beta; the architecture keeps triggers thin so they can be swapped (ADR-021).
- The M0 spikes verified the platform assumptions (`adr/spikes-2026-11.md`). The design changes they caused are ADR-015 to ADR-021: owner actions drive every step, answers need a label, promotion's leak check is not a hook, triage writes no files, and artefacts are found by label and ID.
