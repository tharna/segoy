# The idea studio — spec

> **Roke** is the author's own brain repo (private). These docs use it as the worked example; read it as "your brain", the private repo you create from `kit/brain`.

Version 0.1, 2026-12-28. Not built yet: milestones M10 and M11 in `implementation-plan.md`. Decision: ADR-024.

The idea studio is where words become a product. The owner sees every idea, decides which to raise, shapes one with Claude, and gives it its name. The name is the approval.

## 1. The picture

In Earthsea, Segoy raised the islands from the sea by speaking their true names. The studio shows that.

| In the picture | Means |
|---|---|
| An island | An idea. The higher it stands, the further it has come |
| Its shape | Grown from the idea's ID, so an island always looks the same and can be recognised |
| Something just under the surface, with rings on the water | A proposal from a listener, or a new capture nobody has looked at |
| Land under water | Parked. Lowering the tide shows it |
| A beacon | Waits for the owner |
| Paths of light from one island to others | What it rests on or belongs to |
| A solid outline with a name | A product: approved and handed to the builder |

The picture is a way in, never the only one. Everything in it is also in a **plain list**, one tap away, with the same content and actions. The list is what a screen reader gets, and what shows when the canvas cannot run.

## 2. What the owner can do

1. **See.** All ideas at once. Waiting ones first: questions, proposals, plans ready to be named. Search. Lower the tide to see what is parked.
2. **Decide.** On a proposal or an idea: *raise it*, *leave it*, *let it sink*. Each can be undone until the page is left. Letting it sink asks for a reason, which may be empty.
3. **Answer.** Questions appear where they belong, with options and a default. Own words always work.
4. **Shape.** One idea fills the screen in four layers:

   | Layer | Holds |
   |---|---|
   | Why | The need, and who has it |
   | What | What it does, as numbered points that can be checked |
   | Limits | What it will not do, what it must respect, what it may cost |
   | Order | What comes first, what can wait, the riskiest thing to prove |

   Every line can be edited. Lines that Claude added are marked until accepted. What was found out is behind each line, with its source. A wish in words ("make it work without a network") goes to Claude, and the lines it changes light up when they come back.
5. **Name.** When no question is open, the studio asks for the name. It shows the whole plan once more, as the builder will get it, together with what is left out because it is private. Naming it approves exactly that version.
6. **Say something new.** One field, always there. It makes a capture like any other.
7. **Pause** all automation, and resume it.

Not in the studio: the progress of the building (that is the builder's), reminders, and anything that only the studio could do.

Later (FR-60): reading the brain, the weekly review, "Ask Roke".

## 3. How it works

- Static files in `studio/`: ES modules, canvas, no build step, no packages, nothing from another host.
- It talks only to `api.github.com`, with a fine-grained token the owner makes for the brain and the project repos: issues, pull requests and contents, read and write. The token stays in the browser and is cleared by signing out.
- It keeps nothing else, apart from a cache that can be thrown away.
- Every action is an owner action on GitHub, so it starts the usual tasks (ADR-015):

  | In the studio | On GitHub |
  |---|---|
  | Say something new | Open an issue in the brain |
  | Raise, leave, let sink | Comment `/spec`, `/park` or `/reject <reason>`, add `answered` |
  | Answer | Comment with an `answer` block, add `answered` |
  | Edit a line | Commit to the branch of the open plan PR |
  | Ask for a change in words | Comment on that PR, add `answered` |
  | Name it | Commit the name, then merge that commit |
  | Pause | Open or close the `segoy:paused` issue |

- Merging names the commit that was shown (`sha` in GitHub's merge request). If the branch has moved, GitHub refuses, and the studio shows the new version.
- While a page is open and something is expected, it asks GitHub again at growing intervals with conditional requests. It shows what Claude is doing from the `run` records, and says honestly when it does not know.

**The riskiest assumption** is that shaping in turns works when each turn starts a new cloud session. The proof of concept in M10 measures the time from sending a wish to seeing the changed line. Up to two minutes is good. More than five is a failure, and leads to a new decision (ADR-024) before anything else is built.

Where the plan is while it is shaped: in the brain, as the open spec PR. Only the approved version is promoted. So naming is two steps for the machine (merge in the brain, promotion with leak check, merge in the project) and must feel like one for the owner. The studio shows the promoted text before the last merge, because that is what becomes public.

## 4. Look and feel

- The Segoy design system (`../design-system/`): monospace, glyphs, colour only as meaning, both themes. The sea is a new component there, with its own rules, before it is built here. It uses existing colours only.
- The design system allows no gliding motion. The sea needs calm movement, so it gets a written exception that covers the canvas and nothing else. With `prefers-reduced-motion` it stands still, and nothing is lost.
- Text sits on solid ground, never on moving water.
- Phone first: everything within reach of a thumb, targets at least 48 px, usable at 200 % text size. On a computer the sea and the idea are side by side.
- The keyboard reaches everything. Focus is visible.

## 5. Security

- All text from GitHub is data. It is put on the page as text, never as HTML.
- A strict Content-Security-Policy: own files and `api.github.com`, no inline scripts, no frames.
- Links in ideas and cards open only when tapped, in a new tab, without a referrer, and show their host first.
- The page never shows the token again after it was entered, and never puts it in an address.
- Private lines are marked in the plan, and the promoted text is shown before it leaves the brain.

## 6. Open questions

- Where the files are served from. GitHub Pages is the simplest; the page itself holds nothing private.
- Whether signing in with a pasted token is good enough on a phone, or a password manager makes it so.
