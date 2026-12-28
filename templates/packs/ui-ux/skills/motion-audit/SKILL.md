---
name: motion-audit
description: "Checks animations, transitions, carousels and reduced motion, or why a screen feels janky: animated width or height, transition: all, movement with no pause or no reduced form, loops that never stop. Native motion: the mobile pack."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: motion-audit

Name each defect by the property that moves and the trigger that moves it. "Feels janky" is a symptom, not a finding.

**The numbers are not here.** Durations, ceilings, easings and the reduced-motion policy are the project's own motion tokens (§0c), else [`motion.md`](../../ai-patterns/motion.md) § The duration scale.

A candidate is a finding when all four hold: **it runs** (a reachable screen mounts it and something fires it); **the property, trigger or length is the defect**; **nothing handles it** (no global reset, library setting or token); **it is shown** (a literal value is a static fact; the rest needs § Proof).

## Run

`bash scripts/motion-audit.sh <root>`: one `== §N` group per class, `NOT-RUN` when a lane did not run. Then your library's row in [`references/lanes.md`](references/lanes.md).

- 60 files or fewer: read every stylesheet and component whole first, then use the hits. Read each file §3 lists: motion driven by `requestAnimationFrame` or scroll names no property a search can see, nor do class strings built in `cn()` or `cva()`.
- Many hits: group by property, trigger and wrapper; frequent actions first. One wrapper is one finding with its call sites counted.

## Classes

| § | Ask | Default |
|---|---|---|
| 1 | `transition: all`, `transition-all`, or a bare duration that defaults to all: what really changes here? | low; medium when a layout property moves |
| 2 | A layout or paint property animated? A permanent `will-change`? | medium; high on a frequent action, with a profile |
| 3 | Scroll, parallax, zoom or JavaScript motion with no reduced-motion branch? | medium; high for parallax, zoom, scroll-linked |
| 4 | A literal duration or easing where the scale has a step? The same trigger timed in different ways? | low |
| 5 | Starts by itself, lasts over 5 s, sits beside other content, and nothing pauses it (autoplay, marquee, `setInterval` with `% length`)? | high |
| 6 | Over 400 ms on a frequent action, or over 500 ms and not decorative? | medium |
| 7 | An endless loop over loaded data, a hidden view or a background tab? | medium; low when decorative and paused offscreen |

One step up on a main route, one down for decoration off it. §5 is WCAG 2.2.2, **Level A**: a conformance failure. §3 is 2.3.3, **Level AAA**: a house rule with a AAA criterion named; never write "fails AA".

**What is cheap.** `transform` and `opacity`. `filter` and `backdrop-filter` are recomputed each frame, by radius and area: measure. `box-shadow` and `border-width` paint: for a shadow, fade a stacked layer. An accordion of unknown height may need layout: a review row.

**Reduced motion depends on the trigger, not the length.** Motion from a gesture or scroll respects it at any duration; an incidental transition only when longer than the `base` token. A CSS reset never reaches JavaScript: chart libraries tween on mount and on every change (read the installed version's default), counters and `setInterval` carousels go on. Under reduce, keep the change visible: a cross-fade, not a cut to nothing.

**A pause is a control that stops it.** Previous, next and dots that leave the timer running are not one.

## Safe, drop it

- The reduced-motion reset itself and its essential-spinner exception. A spinner inside a loading branch.
- The autofill workaround (`background-color 5000s`). A toast's `duration`, which is display time.
- A system accordion's height: one row at the primitive. Muted video of 5 s or less, or with controls.
- `isAnimationActive={false}`, `animation: false`.

More: [`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 1–10, 32, 90–95.

## Proof

Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Accessibility and UI states, V98 (motion) and V143 (`document.getAnimations()` census). Fail before, pass after, on the same screen.

- §1, §2: fire the trigger; a layout property is in the census.
- §3, §5: emulate reduce, reload, fire; nothing over 200 ms still runs and the carousel index is the same after 6 s.
- §7: after the data arrived, no running animation has infinite iterations.
- A cost ("drops frames") needs a profile file, CPU throttled, cited by path. Else print `fps: SKIPPED (not profiled)`.

Elsewhere, when installed: autoplay sound and captions, `a11y-code-scan` §12; loops never cancelled on unmount, `render-correctness-scan` §2; interaction cost, `inp-responsiveness`. The fix: `ui-design-sweep` § normalize-motion, by `/polish` or `/enhance-ui`.

## Output

```
motion-audit · lanes: tailwind 4, tw-animate-css · reset: src/index.css:2277 (CSS only) · scale: 150 / 200 / 300 ms
1. src/ui/progress-bar.tsx:72  [report-with-fix]  medium
   §2 layout property: the fill animates width; 6 call sites. Route /import. Proof: census, width, 200 ms.
   Fix: transform: scaleX(var(--p)), once in the primitive.
Verification: 23 candidates → 1 finding · 1 unconfirmed · 5 hardening · 0 pre-existing · 16 refuted
Class coverage: §1 checked (k hits → m findings) · … · device reduced-motion toggle NOT RUN (human lane)
```

- A finding proposes only values the scale holds. `[report-flagged]`: one link unproven, with its probe.
- All seven classes appear: `checked`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed`. Never a reduced-motion pass from source.
- Refute in a second pass ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 4, § 10); run alone, tag rows `self-verified`. Save to `ai/audits/motion-<date>.md`.
