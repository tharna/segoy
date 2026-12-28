# Otak — spec

> **Roke** is the author's own brain repo (private). These docs use it as the worked example; read it as "your brain", the private repo you create from `kit/brain`.

Version 0.2, 2026-12-28. Replaces 0.1, in which Otak was also the place for questions, approvals and status (ADR-025).

**Otak listens.** It catches ideas wherever they turn up and brings them to Segoy. It does not approve, build, show progress or remind. It is named after the small companion animal in Earthsea that rides along everywhere and hears more than people do.

It has three parts:

| Part | Hears | Lives in |
|---|---|---|
| The app | The owner | `<owner>/otak` |
| The report link | The owner, inside another tool | A few lines in each tool; format in Segoy |
| The listeners | The world: security announcements, components, users | Segoy's kit, running in the owner's intake repo |

## 1. Decisions

| Topic | Decision |
|---|---|
| Platform | Android 10 or later (API 29), native Kotlin with Compose |
| Backend | None. The app talks only to the GitHub API |
| What the app may do | Open issues in the brain, and read them to show that they arrived |
| Store | GitHub. The app keeps a queue for sending, and nothing it could not lose |
| Look | The Segoy design system. English UI; captures in any language, kept as typed |
| Distribution | Signed APK from GitHub Releases |
| Photos | Deferred |
| Reminders | None, anywhere |

## 2. The app

One screen: something that listens, and a place to speak or type.

1. **Say it.** Type, or hold to speak. Speech is recognised on the phone, can be edited before sending, and is never stored or uploaded as sound.
2. **It takes it.** No questions, no form, no kinds to choose. Segoy sorts it out. Optional shortcuts for those who want them: `/bug`, `/note`, `/me`, `@project`.
3. **Take it back.** For a short while after sending, one tap undoes it. After that the capture is an issue like any other.
4. **It carries it.** Without a network, captures wait in a queue and are sent when there is one. The app shows how many it carries. None is ever lost, and none is sent twice.

Ways in: launcher, home-screen widget, quick-settings tile, share sheet (text and links from any app), a shortcut for voice, and the report link.

What came of a capture is not shown here. A capture links to its issue, and the studio shows the rest.

**Settings:** GitHub token, brain repo, theme, optional app lock, clear everything.

## 3. The report link

Any tool the owner makes or uses can offer "Tell Otak". It needs no token, no library and no server: it opens a link.

- `otak://report?...` opens the app with the tool, its version, the place in the tool, and the kind (`bug` or `idea`) filled in. The owner adds the words and sends.
- Where Otak is not installed, the tool falls back to GitHub's own new-issue form for its repo, with the same fields in it. This is also what other users of a public tool get. Their reports then come in through the feedback listener.
- The link carries only what the tool shows openly: name, version, screen, the label of the part that was pointed at. Never content the user entered, addresses or logs. The app shows everything before it is sent.
- Anyone can make such a link. So the app never sends by itself, limits the length of each field, and treats all of it as text.

The format is defined in Segoy (`docs/capture-format.md`, milestone M12), so that every tool does it the same way.

## 4. What Segoy makes of a capture

This happens in triage (`workflows.md` §2), not in the app:

- **An idea** becomes an idea.
- **A bug report** becomes an issue in the project it is about.
- **An improvement idea** becomes an idea or a small task for that project.
- **An everyday request** may show that a tool is missing. "I keep forgetting which filter fits the vacuum cleaner" can become an idea for a small list of household parts. Triage first looks for a tool the owner already has, says plainly that it inferred the idea, and drops it if the owner says no. If a pattern of such requests was turned down before, it stays quiet.
- **A need for a reminder** goes to the tool the owner already uses for reminders: triage says so and closes it. If there is none, it is an idea for one. Nothing here reminds.

Otak hears only what is given to it. It does not read the owner's messages, calendar or screen.

## 5. The listeners

Scheduled tasks in a private intake repo that has no access to the brain (ADR-026). Each reads its sources and writes short cards. Segoy turns cards into proposals, and the owner decides.

| Listener | Follows | Runs | Leads to |
|---|---|---|---|
| Security | Dependabot alerts of the owner's repos; announcements of the platforms and services the products run on | Daily | A known vulnerability in use: an issue in the project at once. Otherwise nothing |
| Components | Releases, deprecations and alternatives of the components in use | Weekly | A proposal, when there is something to gain or something will stop working |
| Feedback | Issues and discussions by others in public repos, store reviews | Weekly | A proposal per theme, not per message, with how many said it |

- Dependabot already covers known vulnerabilities in dependencies. The security listener adds what it does not cover, and repeats nothing.
- What to follow is a list in the intake: products, components, platforms, sources. It comes from the brain's project pages through a PR the owner merges, and holds only public names.
- Sources need an official feed, API or page. No scraping behind a login.
- At most five new proposals a week. One that nobody opened for four weeks is parked. A listener whose proposals are never raised says so in the weekly review and suggests turning itself off.

## 6. Look and feel

- The Segoy design system, with tokens generated from `tokens.json` (`dist/android/SegoyTokens.kt`, vendored at a pinned version, never edited by hand). Font sizes become `sp`, everything else `dp`. Otak adds nothing to the palette.
- The screen is dark and quiet, with a pair of eyes that listen: they open when spoken to, follow the finger, and close when there is nothing to hear. This is a new component in the design system first. It is decoration: TalkBack skips it, it stands still when "remove animations" is on, and state is always in words too.
- Components used: `Prompt`, `Button`, `Message`, `StatusLine`, `Field`, `Toggle`, `Sheet`, `Empty`, each as a composable with the same name and rules (`SgPrompt`, …), with a screenshot test in both themes.
- Targets at least 48 dp. Works at 200 % text size. Every command has a tappable equivalent. Glyphs have spoken labels.
- Fonts are bundled. Copy is short, plain and in sentence case.

## 7. Technical design

- Kotlin, Jetpack Compose, one activity. UI → view model → repository → GitHub client and queue.
- The queue is a small local database; WorkManager sends it when there is a network. Each capture has its own ID, which goes into the issue, so that a retry can see that it already arrived.
- Token: fine-grained, for the brain repo only, with issues read and write and nothing else. Encrypted with the Android Keystore. Device-flow sign-in later.
- No analytics, no crash reporting, no other hosts.
- Release builds are made and signed by GitHub Actions.

## 8. Privacy and security

- Captures are private: optional app lock, hidden in the task switcher, no capture text in notifications.
- A lost phone can at most read and add issues in the brain; revoking the token on GitHub ends that.
- The app's repo is public: no repo names other than placeholders, no tokens, no personal sample data.
- Text from outside never reaches the app.

## 9. How it gets built

The app is built from a product plan like any other project (ADR-023). Its slices, first to last:

- **O1 Say it**: token, brain repo, text → issue, queue, take it back, share sheet. First of all a proof that an issue opened by the app starts triage (it uses the owner's own token, so it should).
- **O2 Hear it in tools**: the report link.
- **O3 Quick to hand**: widget, quick-settings tile, voice.
- **O4 Polish**: device-flow sign-in, app lock, release automation.

The report link's format and the listeners are built in Segoy (milestones M12 and M13 in `implementation-plan.md`). The earlier milestones O2 Inbox, O3 Status and O5 Brain are gone; what they were for is in the idea studio.

Limits for the agents that build it: they cannot run a phone, so they verify with unit, view-model and screenshot tests, and the owner tries each build. An Android build needs its own cloud environment that allows `dl.google.com`, with the SDK installed by its setup script (spike S8, `adr/spikes-2026-11.md`). `compileSdk` is 36 until the build tools handle `37.0`.

## 10. Open questions

- Which speech recognition works on the phone for smaller languages such as Finnish.
- Which tools get the report link first.
