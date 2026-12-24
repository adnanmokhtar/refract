---
name: direction-vocabulary
description: "Pattern: the enumerated positions on the four STRUCTURAL divergence axes — IA archetype, grid logic, shape language, density register — that make creative-director's divergence check generative instead of hopeful"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Direction vocabulary

> **Hard rule.** Directions differ in **structure**, never in paint. Each pair differs on **2 or more of the four axes** below, and each direction names its position on all four. Type, colour and motion do not count: two directions with one structure and two palettes are one direction.

Asked for three directions, a model gives one idea in three tints. These positions are what to choose from. They say how a screen is **organised**, never how it looks, so using one is not copying a style.

**Used by** `creative-director` (before any concept text), `/art-direct` when a direction must be made again, and `/redesign` to choose a page's archetype. **Not** for palettes or typefaces, and not the 16 usability axes of [`axis-catalog.md`](axis-catalog.md), which are another list.

**Stop when** a direction leaves an axis unnamed; two share 3 or more positions; a position has no job it serves (unused is not a reason); or a new position comes without its job, its failure and where it does not fit. This list is open: add with those three.

**Method:** choose the positions first, from the screen's main verb, then write the sentence that says why they serve this product's promise.

```
A: triage-stream · rail-and-body · keyline · compact + inline bulk-resolve
B: split-context · strict-column · keyline · compact + contextual-peek      → differs on 3: fine
C: triage-stream · rail-and-body · soft-elevation · compact + inline bulk-resolve → 1 axis from A: make it again
```

## Axis 1 — IA archetype

| Archetype | Verb | Structure | Fails when | Not for |
|---|---|---|---|---|
| **compare-grid** | choose between | equal items, differences on one line | nothing is recommended | one item, a clear default |
| **triage-stream** | work through | a queue, most urgent first, each row with its own action | no sense of done | reference material |
| **focus-canvas** | make | one object fills the frame, tools at the edges | tools cannot be found | tasks that are decided, not made |
| **guided-flow** | complete | one decision per step, back is safe | one screen would do | experts on a known path |
| **dashboard-of-one-number** | check | one number, the rest explains it | it is the wrong number | several equal owners |
| **split-context** | cross-check | list and detail side by side | both too narrow | small screens |
| **layered-drill** | investigate | summary opens deeper, parent stays | a maze | flat data |
| **canvas-of-relations** | understand structure | position and links carry meaning | chaos | ordered data |
| **command-surface** | act fast | keyboard first | nobody has learned it | occasional or touch users |
| **narrative-scroll** | be convinced | one argument, section by section | used on a working tool | daily use |

## Axis 2 — Grid / layout logic

| Logic | Gives | Fails when | Not for |
|---|---|---|---|
| **strict-column** | dense, engineered | monotone | content that needs scale contrast |
| **editorial-asymmetric** | one dominant field, a narrow counterweight | the imbalance is timid | dense operations |
| **modular-card** | independent, movable units | everything is a card | one reading order |
| **baseline-locked** | typographic precision | mixed content, long translations | media, user content |
| **canvas-free** | position has meaning | the freedom is unused | what must reflow to 320 px |
| **rail-and-body** | fixed rail, scrolling body | the rail keeps growing | tools with one screen |
| **centred-measure** | one column at reading width | wide screens are wasted | comparison, density |

## Axis 3 — Shape language

| Language | Decision | Fails when | Not for |
|---|---|---|---|
| **keyline** | hairlines, no shadows | contrast is loose | strong stacking |
| **soft-elevation** | layered shadows, large radii | everything floats | high density |
| **hard-geometric** | little or no radius | it looks unfinished | warm consumer products |
| **pill-and-round** | full rounding | toy-like, wastes width | dense, professional tools |
| **inset-panel** | sunken wells group content | it looks dated | a current look |
| **rule-and-band** | full-width rules and bands | it turns to stripes | cards |

## Axis 4 — Density register & signature interaction

The two move together. Density is a rule per kind of surface, set by how often and how expertly people use it.

| Register | Serves | Fails when |
|---|---|---|
| **compact** | daily operators, triage | occasional users; targets under the floor |
| **cozy** | mixed use | nobody chose it |
| **comfortable** | occasional users, onboarding | real data means endless scrolling |
| **editorial** | reading, persuasion | people are working |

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

Each direction still owes all three, and they must fit the structure:

- **Type class:** geometric · humanist · grotesk · mono · serif · slab. A class, never one brand's family.
- **Colour concept:** ink and one signal · duotone · saturated mono · neutral with an earned accent · full categorical.
- **Motion:** crisp-mechanical · soft-organic · editorial-cut · minimal-functional, with times from [`motion.md`](motion.md) § The duration scale.

## Common mistakes

- "Make it look like that famous site": a borrowed skin.
- Naming `triage-stream` and drawing a compare-grid.
- Changing all four axes each time: two is enough, and one of three usually serves no job.
- Compact against comfortable as the only difference: that is one axis.
