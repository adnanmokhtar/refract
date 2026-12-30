---
name: direction-vocabulary
description: "Pattern: the structural positions a design direction chooses from (archetype, grid, shape, density), so that three directions are really three"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Direction vocabulary

> **Hard rule.** Directions differ in **structure**, never in paint. Each pair differs on **2 or more of the four axes** below, and each direction names its position on all four. Type, colour and motion do not count: two directions with one structure and two palettes are one direction.

Asked for three directions, a model gives one idea in three tints. These positions are what to choose from. They say how a screen is **organised**, never how it looks. Used by `creative-director` before any concept text; an ordinary screen is composed by `compose-a-screen.md` instead. They are not the 16 usability axes.

**Method:** choose the positions first, from the screen's main verb, then write the sentence that says why they serve this product's promise.

```
A: triage-stream · rail-and-body · keyline · compact + inline bulk-resolve
B: split-context · strict-column · keyline · compact + contextual-peek      → differs on 3: fine
C: triage-stream · rail-and-body · soft-elevation · compact + inline bulk-resolve → 1 axis from A: make it again
```

**Stop when** a direction leaves an axis unnamed; a position has no job it serves (unused is not a reason; changing all four each time usually serves none); the name says `triage-stream` and the drawing is a compare-grid. The list is open: a new position comes with its job, its failure and where it does not fit.

## Axis 1 — IA archetype

| Archetype | Verb | Structure | Fails when |
|---|---|---|---|
| **compare-grid** | choose between | equal items, differences on one line | nothing is recommended |
| **triage-stream** | work through | a queue, most urgent first, each row with its own action | no sense of done |
| **focus-canvas** | make | one object fills the frame, tools at the edges | tools cannot be found |
| **guided-flow** | complete | one decision per step, back is safe | one screen would do; experts |
| **dashboard-of-one-number** | check | one number, the rest explains it | it is the wrong number |
| **split-context** | cross-check | list and detail side by side | both too narrow; small screens |
| **layered-drill** | investigate | summary opens deeper, parent stays | a maze; flat data |
| **canvas-of-relations** | understand structure | position and links carry meaning | chaos; ordered data |
| **command-surface** | act fast | keyboard first | nobody has learned it; touch |
| **narrative-scroll** | be convinced | one argument, section by section | used on a working tool |

## Axis 2 — Grid / layout logic

| Logic | Gives | Fails when |
|---|---|---|
| **strict-column** | dense, engineered | monotone |
| **editorial-asymmetric** | one dominant field, a narrow counterweight | the imbalance is timid; dense operations |
| **modular-card** | independent, movable units | everything is a card |
| **baseline-locked** | typographic precision | mixed content, long translations |
| **canvas-free** | position has meaning | the freedom is unused; it must reflow to 320 px |
| **rail-and-body** | fixed rail, scrolling body | the rail keeps growing |
| **centred-measure** | one column at reading width | wide screens are wasted; comparison |

## Axis 3 — Shape language

| Language | Decision | Fails when |
|---|---|---|
| **keyline** | hairlines, no shadows | contrast is loose |
| **soft-elevation** | layered shadows, large radii | everything floats; high density |
| **hard-geometric** | little or no radius | it looks unfinished; warm consumer products |
| **pill-and-round** | full rounding | toy-like, wastes width; professional tools |
| **inset-panel** | sunken wells group content | it looks dated |
| **rule-and-band** | full-width rules and bands | it turns to stripes |

## Axis 4 — Density register & signature interaction

The two move together; compact against comfortable alone is one axis. Density is a rule per kind of surface, set by how often and how expertly people use it: **compact** (daily operators, triage) · **cozy** (mixed use; fails when nobody chose it) · **comfortable** (occasional users, onboarding; real data means endless scrolling) · **editorial** (reading, persuasion).

A signature move removes a step of the job. Name the measure it moves, and how it behaves on a phone, in RTL and with reduced motion.

| Move | Removes | Fails when |
|---|---|---|
| **inline bulk-resolve** | leaving the list to act on many | one wrong click destroys |
| **command-palette-first** | hunting in menus | it is never discovered |
| **progressive-reveal canvas** | a full editor for a small edit | closing loses the work |
| **optimistic-commit-with-undo** | waiting for the server | a failure reverts in silence |
| **inline-compare pin** | losing the reference item | pins become a second list |
| **live-filter-as-you-type** | submitting to learn it was wrong | results jump under the cursor |
| **contextual-peek** | opening a page for one detail | the peek becomes the page |

## Registers are not axes

Each direction still owes all three, and they must fit the structure: **type class** (geometric, humanist, grotesk, mono, serif, slab; a class, never one brand's family) · **colour concept** (ink and one signal, duotone, saturated mono, neutral with an earned accent, full categorical) · **motion** (crisp-mechanical, soft-organic, editorial-cut, minimal-functional, with times from [`motion.md`](motion.md) § The duration scale).
