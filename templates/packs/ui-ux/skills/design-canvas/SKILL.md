---
name: design-canvas
description: "Use when asked to sketch, mock up or draw a screen, flow or product for someone to approve before any code. Draws artboards on one pan and zoom page that opens anywhere: every state, in the app's real design values or free of them, with computed contrast. Writes only under ai/design/canvas/. The visual approval step of /redesign and /art-direct."
kind: skill
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: design-canvas

The thing you send to a client or a founder to hear "yes, but move that", before code exists. It designs; it changes no component, token or route.

## Ask one question first: `$SOURCE`

- **`system`**: it must speak the app's own visual language.
- **`independent`**: it may leave it (a landing page, a new product).

Ask; never infer. This is a permission the product's owner holds, unlike the diagnosis in [`redesign.md § Phase 1`](../../commands/redesign.md), which you work out yourself. Never assume `independent` for a screen in the repo.

Other inputs: `$SCOPE`; `$FIDELITY` `wireframe` (grey boxes, real words) or `hifi` (default with `system`); `$FRAMES` (default the app's main size: phone 390×844, tablet 834×1194, desktop 1440×900).

## Halt on

- a `var(--x)`, a utility class or any unresolved token in an artboard: the frame has none of the app's styles, so it draws nothing and says nothing. **Every value is a literal.**
- a `system` value not read from the repo in this run, with its source in the manifest. Memory of similar apps is not a source.
- a write outside `ai/design/canvas/`.
- a set with only the happy path.
- the wrong text direction for the app.
- a handover with no computed floor, no self-critique, or that reads as if the app had changed.

## Procedure

1. **Resolve the system** (`system` only): `_extracted-idioms.md`, then the token source, then the real source of each component used, because heights, icon sizes and states live there. Follow each alias to its last literal. Lift exact numbers: `13px` stays `13px`. One artboard is one theme.
2. **List the surfaces** and the main act of each. Layout archetypes: [`direction-vocabulary.md`](../../ai-patterns/direction-vocabulary.md).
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
5. **Render** `canvas.html`: one self-contained page, each artboard in its own sandboxed frame, drag to pan, wheel to zoom, a name above each. No outside request except a font in use. In Claude Code, the bundled design-canvas can open the same fragments for editing; its absence is no error, and nothing may need it.
6. **Check** (below), fix, then hand over: as a link when the tool can, else the file path.

## The usability floor

Every value is a literal, so compute it. Print numbers, not ticks:

1. Text contrast 4.5:1, large text 3:1 (1.4.3).
2. Input borders, focus rings, chart series, icon buttons 3:1 (1.4.11).
3. Targets 24×24 px (2.5.8), or the platform's own: 44 pt on iOS, 48 dp on Android.
4. No state by colour alone (1.4.1).
5. No sideways scroll at 320 px on a phone frame (1.4.10).

A check you could not do is `NOT RUN` with the reason: silence reads as a pass. Focus order, keyboard and screen readers are judged later on the built screen (`@ux-reviewer`).

## The quality bar

Score the drawing against [`redesign.md § Design principles`](../../commands/redesign.md), fix the weakest lens, score again, then hand over. A drawing carries structure, hierarchy, rhythm, load, states, consistency, direction, modern look and words. It **cannot** carry motion, speed or keyboard behaviour; responsive only with two frames; "beats today" only beside a picture of today, else `NOT COMPARED`. **Name the deferred ones every time**, so "approved" does not come to cover them.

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

Say plainly that **nothing in the app has changed**, and name the next command:

- `system`: **`/redesign <scope> --from-canvas=<path>`**, which checks it (§ Phase 4.5) and builds it. A page that does not exist yet: **`/add-feature`**, naming the canvas as its reference.
- `independent`: **`/art-direct <scope>`**. `/redesign` refuses this canvas. After the language is codified, draw it again at `system`; never edit the manifest to say so.

Not for: a real page from an outside reference (`/clone-design`), pictures of what exists (`/ui-crawl`), variants of a live screen (`design-iterate`).
