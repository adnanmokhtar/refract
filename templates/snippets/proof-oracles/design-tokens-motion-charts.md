# Proof oracles: design tokens, motion and charts

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Prove it on a **production build** driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus the state that shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible": automation finds part of the problem. Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Axe at route-state** (V88, V94, V97, V98, V101–V103, V142): One axe rule id has no violation node at the route-state, with the WCAG 2.2 tag set; `incomplete` nodes are listed, never dropped
- **Keyboard path** (V87, V90, V92, V95, V96, V99, V100, V142): Tab reaches the control, Enter / Space activate it, Escape closes what it opened, focus returns to the trigger, nothing traps focus outside a modal
- **Media emulation** (V89, V98, V143): Under `reducedMotion: 'reduce'` no long animation runs; under `forcedColors: 'active'` the focus ring is still drawn

## Design tokens, motion and chart encoding

## Token conformance

On a production build, at each route × theme, after the route's own content marker is visible. Resolve the palette from
`getComputedStyle(document.documentElement).getPropertyValue('--token')` for every declared token, normalise each colour by
painting it on a 1×1 canvas (`ctx.fillStyle = v; ctx.fillRect(0, 0, 1, 1); ctx.getImageData(0, 0, 1, 1).data`) so hex,
`rgb()` and `oklch()` compare equal, and resolve the spacing and type scales to px. Then sample every visible element's
`color`, `background-color`, `border-*-color`, `outline-color`, `padding-*`, `margin-*`, `gap`, `font-size`,
`border-radius` and `z-index`; report (value, count, example selector) for every value not in the set. Exclude
`transparent`, `rgba(0, 0, 0, 0)`, `0px`, `auto`, `currentColor`-derived borders, iframes and `svg *`. **Theme flip:** run
light and dark; an element whose colour is identical in both while the tokens around it change is a literal on a themed
surface. **Fails first:** the literal's value (or the off-scale px) is in the list with the candidate's selector before the
fix, and gone after it, with nothing new added. Translucent tokens compare as their composited value; a ±1-channel
difference is rounding. One run confirms or refutes whole groups of static hits: a literal that never renders is dead code.
`design-token-audit` (ui-ux pack) carries the full `offToken` helper.

## Behavioural diff vs the DS component

Render the design-system component and the local re-implementation in the same state (open, focused, with an error) on
the same route or story. Run the keyboard path (Tab in, Enter / Space, Escape, focus return to the trigger) and axe at the
route-state on both. **Fails first:** the DS component passes and the local copy fails at least one step. After the fix
(the copy replaced by the DS component, or the DS component extended) both pass. A copy that passes every step is visual
drift only: the finding keeps its visual severity, never the behavioural one.

## Animation census

```ts
export const census = (page: Page) => page.evaluate(() => document.getAnimations().map((a) => {
  const t = a.effect?.getComputedTiming(); const el = (a.effect as KeyframeEffect | null)?.target as Element | null;
  return { kind: a.constructor.name, name: (a as CSSAnimation).animationName ?? (a as CSSTransition).transitionProperty ?? a.id,
    props: [...new Set(((a.effect as KeyframeEffect | null)?.getKeyframes() ?? []).flatMap((k) => Object.keys(k))
      .filter((p) => !['offset', 'easing', 'composite', 'computedOffset'].includes(p)))],
    duration: t?.duration, iterations: t?.iterations, state: a.playState,
    target: el ? el.tagName.toLowerCase() + '.' + [...el.classList].slice(0, 3).join('.') : '' };
}));
```

Trigger the hover, press, state change or mount, then census. A CSS transition reports the property that really moved even
when it was declared `all`; a Web Animations or Motion animation reports its keyframe properties. **Fails first:** a
layout property (`width`, `height`, `top`, `left`, `margin`, `padding`, `font-size`), a duration over the
`motion.md` ceiling, or (after the data marker is visible) an `iterations: Infinity` animation in `running` state is in
the list before the fix and absent after it. A `requestAnimationFrame`- or scroll-listener-driven animation is invisible
here: prove it with a DevTools trace (§ Trace insight). A cost claim (frames dropped) always needs a trace or profile file
on a throttled mobile profile; the census proves existence only.

## Rendered chart geometry

Read the chart's SVG on the route, with the route's data or a seeded fixture holding a null, a zero and a large value:
`text` nodes for the axis ticks, `rect` bounding-box heights for bars, `circle` `r` for bubbles, the line `path` across the
null. **Fails first:** the lowest value tick on a bar, column or area chart is not 0; two bars' height ratio differs from
their value ratio; two circles' area ratio (r²) differs from their value ratio; the path stays continuous across the
seeded null, or a zero mark appears where the reading was missing. A canvas renderer has no DOM marks: switch it to its
SVG renderer for the test, or read its option model.

## Colour-vision emulation

Chromium only, through a CDP session:

```ts
const cdp = await page.context().newCDPSession(page);
for (const type of ['deuteranopia', 'protanopia', 'tritanopia', 'achromatopsia'] as const) {
  await cdp.send('Emulation.setEmulatedVisionDeficiency', { type });
  await page.locator(chart).screenshot({ path: `${out}/${type}.png` });
}
await cdp.send('Emulation.setEmulatedVisionDeficiency', { type: 'none' });
```

**Fails first:** under at least one type two series cannot be told apart by any channel but colour (no label, pattern,
marker shape or direct label separates them), or a series' computed colour falls below 3:1 against the plot background
(1.4.11). After the fix (a second channel, direct labels, a CVD-safe ramp) every screenshot separates the series and every
ratio clears 3:1, in light and dark. The screenshots are the artifact the report cites; "looks distinguishable" with no
artifact is not a result.

## Class variants

### V141. Design-token drift: token conformance

- **Proof**: Every rendered colour, spacing, type and radius value at the route × theme is in the resolved token set (canvas-normalised); a value that stays identical across themes while its tokens change is the themed miss
- CSS; a locally defined SCSS variable; styled-components / Emotion; an inline style; a Tailwind arbitrary value; the Tailwind default palette on a semantic theme; a component SVG `fill`; raw-scale theme access (`theme.colors.blue[500]`)
- the dark-theme variant of the swapped token; the hover, focus and disabled states of the same control

### V142. Re-implemented DS component: behavioural diff, keyboard path, axe at route-state

- **Behavioural diff vs the DS component**: The same keyboard path and axe run pass on the design-system component and fail on the local re-implementation, both opened
- a styled `<button>`; an `<a>` styled as a button; a hand-rolled `div role="dialog"`; a native `<select>`; `<input type="checkbox">`; a tooltip via `title` or a hover `div`; tabs built from buttons and state; a toast as a fixed `div`

### V143. Motion: animation census, media emulation

- **Proof**: `document.getAnimations()` at the route-state lists no layout or paint property, no duration over the ceiling, and no infinite animation still running on loaded content
- `transition: all`; a bare duration; `transition-[width]`; `@keyframes` on height; Motion `animate={{ height }}`; GSAP on `left`; a permanent `will-change`; an animated `filter: blur()`
- a looping Lottie on a hidden tab; a shimmer over loaded data; an autoplay carousel past 5 s; parallax and scroll-linked motion under `reducedMotion: 'reduce'`

### V144. Chart encoding: rendered chart geometry, colour-vision emulation

- **Proof**: The value axis's lowest tick is 0 on a length mark; rendered bar heights and circle areas are proportional to their values; a seeded null breaks the path
- **Proof**: Under each CDP vision-deficiency type the series stay distinguishable, and each series clears 3:1 against the plot background
- Recharts, Chart.js, ECharts, Vega-Lite, hand-rolled d3 SVG and a canvas renderer; a bar axis from 50; a value mapped to radius; two y-axes; `connectNulls` / `spanGaps`; `?? 0` in the data transform
- 2, 8 and 12 series; light and dark; print (greyscale)
