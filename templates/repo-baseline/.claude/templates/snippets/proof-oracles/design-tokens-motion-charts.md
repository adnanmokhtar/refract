# Proof oracles: design tokens, motion and charts

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Axe at route-state** (V88, V94, V97, V98, V101–V103, V142): one axe rule id has no violation node at the route-state, with the WCAG 2.2 tag set; `incomplete` nodes are listed, never dropped
- **Keyboard path** (V87, V90, V92, V95, V96, V99, V100, V142): Tab reaches the control, Enter / Space activate it, Escape closes what it opened, focus returns to the trigger, nothing traps focus outside a modal
- **Media emulation** (V89, V98, V143): under `reducedMotion: 'reduce'` no long animation runs; under `forcedColors: 'active'` the focus ring is still drawn

## Token conformance

At each route × theme, after the route's own content marker is visible. Resolve every declared token from the root's computed style;
normalise each colour by painting it on a 1×1 canvas and reading the pixel, so hex, `rgb()` and `oklch()` compare equal; resolve the
spacing and type scales to px. Then sample every visible element's colours, padding, margin, `gap`, `font-size`, `border-radius` and
`z-index`, and report (value, count, example selector) for every value not in the set. Exclude `transparent`, `0px`, `auto`,
`currentColor`-derived borders, iframes and `svg *`. `design-token-audit` (ui-ux pack) carries the full `offToken` helper.

**Theme flip:** an element whose colour is identical in light and dark while the tokens around it change is a literal on a themed
surface. **Fails first:** the literal's value is in the list with the candidate's selector before the fix and gone after it, with
nothing new added. Translucent tokens compare as their composited value; a ±1-channel difference is rounding. One run confirms or
refutes whole groups of static hits: a literal that never renders is dead code.

## Behavioural diff vs the DS component

Render the design-system component and the local re-implementation in the same state on the same route or story; run the keyboard path
and axe on both. **Fails first:** the DS component passes and the local copy fails at least one step; after the fix both pass. A copy
that passes every step is visual drift only: the finding keeps its visual severity, never the behavioural one.

## Animation census

Trigger the hover, press, state change or mount, then list `document.getAnimations()`: for each its keyframe properties (minus
`offset`, `easing`, `composite`, `computedOffset`), `getComputedTiming()` duration and iterations, play state and target. A CSS
transition reports the property that really moved even when it was declared `all`. **Fails first:** a layout property (`width`,
`height`, `top`, `left`, `margin`, `padding`, `font-size`), a duration over the `motion.md` ceiling, or (after the data marker is
visible) an `iterations: Infinity` animation in `running` state is in the list before the fix and absent after it.

An animation driven by `requestAnimationFrame` or a scroll listener is invisible here: prove it with a DevTools trace (§ Trace
insight). The census proves existence only; a cost claim (frames dropped) needs a trace or profile file on a throttled mobile profile.

## Rendered chart geometry

Read the chart's SVG on the route with a fixture holding a null, a zero and a large value. **Fails first:** the lowest value tick on a
bar, column or area chart is not 0; two bars' height ratio differs from their value ratio; two circles' area ratio (r²) differs from
their value ratio; the line `path` stays continuous across the null, or a zero mark appears where the reading was missing. A canvas
renderer has no DOM marks: switch it to its SVG renderer for the test, or read its option model.

## Colour-vision emulation

Chromium only, through a CDP session: `Emulation.setEmulatedVisionDeficiency` with `deuteranopia`, `protanopia`, `tritanopia` and
`achromatopsia`, a screenshot of the chart under each, then `none`.

**Fails first:** under at least one type two series cannot be told apart by any channel but colour, or a series' computed colour falls
below 3:1 against the plot background (1.4.11). After the fix (a second channel, direct labels, a CVD-safe ramp) every screenshot
separates the series and every ratio clears 3:1, in light and dark. The report cites the screenshots; "looks distinguishable" with no
artifact is not a result.

## Class variants

### V141. Design-token drift: token conformance

- **Proof**: every rendered colour, spacing, type and radius value at the route × theme is in the resolved token set (canvas-normalised); a value that stays identical across themes while its tokens change is the themed miss
- a locally defined SCSS variable; CSS-in-JS; an inline style; a Tailwind arbitrary value; the Tailwind default palette on a semantic theme; a component SVG `fill`; raw-scale theme access (`theme.colors.blue[500]`)
- the dark-theme variant of the swapped token; the hover, focus and disabled states of the same control

### V142. Re-implemented DS component: behavioural diff, keyboard path, axe at route-state

- **Behavioural diff vs the DS component**: the same keyboard path and axe run pass on the design-system component and fail on the local re-implementation, both opened
- a styled `<button>`; an `<a>` styled as a button; a hand-rolled `div role="dialog"`; a native `<select>`; `<input type="checkbox">`; a tooltip via `title` or a hover `div`; tabs built from buttons and state; a toast as a fixed `div`

### V143. Motion: animation census, media emulation

- **Proof**: `document.getAnimations()` at the route-state lists no layout or paint property, no duration over the ceiling, and no infinite animation still running on loaded content
- `transition: all`; a bare duration; `transition-[width]`; `@keyframes` on height; Motion `animate={{ height }}`; GSAP on `left`; a permanent `will-change`; an animated `filter: blur()`
- a looping Lottie on a hidden tab; a shimmer over loaded data; an autoplay carousel past 5 s; parallax and scroll-linked motion under `reducedMotion: 'reduce'`

### V144. Chart encoding: rendered chart geometry, colour-vision emulation

- **Proof**: the value axis's lowest tick is 0 on a length mark; rendered bar heights and circle areas are proportional to their values; a seeded null breaks the path
- **Proof**: under each CDP vision-deficiency type the series stay distinguishable, and each series clears 3:1 against the plot background
- a bar axis from 50; a value mapped to radius; two y-axes; `connectNulls` / `spanGaps`; `?? 0` in the data transform; a canvas renderer
- 2, 8 and 12 series; light and dark; print (greyscale)
