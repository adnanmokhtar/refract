---
name: design-canvas
description: "Draws a screen, flow or product as artboards on one page for someone to approve before any code: every state, in the app's real values or free of them. Writes only under ai/design/canvas/. Not for variants of a live screen (design-iterate)."
kind: skill
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: design-canvas

The thing you send to a client or a founder to hear "yes, but move that", before code exists. It designs; it changes no component, token or route.

## Ask one question first: `$SOURCE`

- **`system`**: it must speak the app's own visual language.
- **`independent`**: it may leave it (a landing page, a new product).

Ask; never infer (told already: do not ask again). This is a permission the product's owner holds, unlike the diagnosis in [`redesign.md § Phase 1`](../../commands/redesign.md), which you work out yourself. Never assume `independent` for a screen in the repo.

Other inputs: `$SCOPE`; `$FIDELITY` `wireframe` (grey boxes, real words) or `hifi` (default with `system`); `$FRAMES` (default the app's main size: phone 390×844, tablet 834×1194, desktop 1440×900).

## Halt on

- a `var(--x)`, a utility class or any unresolved token in an artboard: the frame has none of the app's styles, so it draws nothing and says nothing. **Every value is a literal.**
- a `system` value not read from the repo in this run, with its source in the manifest. Memory of similar apps is not a source.
- a write outside `ai/design/canvas/`.
- a set with only the happy path, or the wrong text direction for the app.
- a handover with no computed floor, no self-critique, or that reads as if the app had changed.

## Procedure

1. **Resolve the system** (`system` only): `_extracted-idioms.md`, then the token source, then the real source of each component used, because heights, icon sizes and states live there. Follow each alias to its last literal: `13px` stays `13px`. One artboard is one theme.
2. **List the surfaces** and the main act of each. Find its idea by [`an-idea-of-its-own.md`](../../ai-patterns/an-idea-of-its-own.md), lay each out by [`compose-a-screen.md`](../../../../snippets/compose-a-screen.md), to the numbers of [`screen-standard.md`](../../references/screen-standard.md); a phone also by [`phone-in-the-hand.md`](../../ai-patterns/phone-in-the-hand.md). Archetypes: [`direction-vocabulary.md`](../../ai-patterns/direction-vocabulary.md).
3. **Draw the states each can be in:** empty (the most useful and most skipped), loading, error with real words, full (long names, large numbers, a longer translation). Name any you skip and why.
4. **Lay out** one row per surface, 80 px or more between frames and 120 px between rows. One canvas per feature, never one per product. An artboard is a plain HTML fragment, no framework, script or template. `canvas.json`:

   ```json
   {
     "artboards": [{ "file": "OrdersList.artboard.html", "x": 0, "y": 0, "w": 390, "h": 844 }],
     "annotations": [{ "id": "note-empty", "x": 470, "y": -110, "w": 300, "text": "New: the app has no empty state today. Keep this filter?" }],
     "launch": { "view": "canvas" }
   }
   ```

   Sizes are CSS px at zoom 1, equal to the artboard's own size. Notes hold the questions you want answered.
5. **Render** `canvas.html`: one self-contained page, each artboard in its own sandboxed frame, drag to pan, wheel to zoom, a name above each. No outside request except a font in use. **Open it and look** before you hand it over.
6. **Check** (below), fix, then hand over: as a link when the tool can, else the file path.

**A flow somebody repeats is drawn clickable**, not as still frames: one self-contained `prototype.html` at the phone's own size, real acts, real waits, the device's own connection (`navigator.onLine`, its events), each state also reachable by address (`?screen=…&state=…`) for pictures. Then walk it by script: the round, a double press, the network cut and back.

## The usability floor

Measure each screen: `node .claude/skills/design-score/scripts/screen-numbers.mjs <file or url> --row=<css> --mark=<css> --acts="<css>;<css>" --palette=<token file> --hard`, which measures again on a small phone and with large text. Print numbers, not ticks: text contrast 4.5:1, large text 3:1 · input borders, focus rings, chart series, icon buttons 3:1 · targets 24×24 px, or 44 pt on iOS and 48 dp on Android · no state by colour alone · no sideways scroll at 320 px on a phone frame.

A check you could not do is `NOT RUN` with the reason: silence reads as a pass. Focus order, keyboard and screen readers are judged later on the built screen (`@ux-reviewer`).

## The quality bar

Score the drawing on the thirteen areas of [`screen-standard.md`](../../references/screen-standard.md), mend the lowest, measure again; hand over when none is under 8. A drawing **cannot** carry motion, speed or keyboard behaviour; responsive only with two frames; "beats today" only beside a picture of today, else `NOT COMPARED`. **Name the deferred ones every time**, so "approved" does not come to cover them.

## Encodability

| Artboard | Builds from | New work |
|---|---|---|
| OrdersListError | none | **new**: inline retry the system has no component for |

No new work anywhere is usually a restyle. New work in every row is a fantasy.

## Output

```
ai/design/canvas/<scope>/
├── MANIFEST.md              # $SOURCE, what was matched with sources, states drawn and skipped, encodability,
│                            # floor ratios and NOT RUN, scores, deferred lenses, open questions
├── canvas.json
├── canvas.html              # the deliverable
└── <Name>.artboard.html
```

Left to choose the look yourself: [`choose-a-design.md`](../../references/choose-a-design.md), and hand over one.

Say plainly that **nothing in the app has changed**, and name the next command:

- `system`: **`/redesign <scope> --from-canvas=<path>`**, which checks it (§ Phase 4.5) and builds it. A page that does not exist yet: **`/add-feature`**, naming the canvas as its reference.
- `independent`: **`/art-direct <scope>`**. `/redesign` refuses this canvas. After the language is codified, draw it again at `system`; never edit the manifest to say so.
