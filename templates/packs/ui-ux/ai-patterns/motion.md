---
name: motion
description: "Pattern: Motion + Animation"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Motion + Animation

> **Hard rule.** Animate `transform` and `opacity`. Take each duration from § The duration scale, the only source of those numbers. Respect `prefers-reduced-motion` by **what triggers the motion**, not by its length. No motion without a purpose.

**Use it** to show a change of state, where something came from, or that a press worked. **Not** as an ambient loop, for decoration, or on a screen used 200 times an hour: there, speed is the feature.

**Before new motion, cite `path:line` for:** the duration and easing tokens, and the reduced-motion handling (missing: add it first). Longer than `base`, over a quarter of the screen, or not `transform`/`opacity`: also a measurement on a slow phone.

## The duration scale

| Kind | Token | Range |
|---|---|---|
| Press, toggle, hover, focus | `fast` | **100–150 ms** |
| Open, close, expand, tab, list add or remove | `base` | **200–300 ms** (250) |
| Page change | `slow` | **300–400 ms** (400) |
| An action done often | — | **over 400 ms is a finding** |
| Any motion that is not decoration | — | **over 500 ms is forbidden** |

```ts
duration: { fast: 150, base: 250, slow: 400 }
ease:     { out: 'cubic-bezier(0.2, 0, 0, 1)',      // entering
            in:  'cubic-bezier(0.4, 0, 1, 1)',      // leaving
            inOut: 'cubic-bezier(0.4, 0, 0.2, 1)' } // changing state
```

Never make a person wait for an animation.

## Common patterns

- **Reveal:** opacity 0 to 1 and `translateY(8px)` to 0, `base`, ease-out.
- **Skeleton:** the shape of the result, or it causes a layout jump.
- **List or panel:** name the properties; `transition: all` also moves the ones you did not mean.
- **Page change:** the View Transitions API as an extra; navigation works the same without it.
- Libraries: CSS for most things; Motion for React (`motion/react`, once called Framer Motion); GSAP for complex timelines.

## Accessibility: `prefers-reduced-motion`

Motion from scrolling or a gesture (parallax, zoom, autoplay) respects it at **any** length. A small incidental transition needs it only above `base`. Best is opt-in:

```css
@media (prefers-reduced-motion: no-preference) {
  .drawer { transition: transform var(--duration-base) var(--ease-out); }
}
```

A global reset (`* { animation-duration: 0.01ms !important; … }`) is a stopgap: it also removes motion that carries meaning (progress), and it **never reaches JavaScript** or scroll-driven motion. There, ask `matchMedia('(prefers-reduced-motion: reduce)')`. Reduce is not remove: a cross-fade still shows that something changed.

Content that moves by itself for over 5 s needs a pause control (WCAG 2.2.2, Level A).

## Performance

- `width`, `height`, `top`, `left`, `margin` and `font-size` lay the page out again on every frame.
- `filter` is redrawn each frame; a large `blur()` is often the dearest thing on the page. Measure.
- `will-change` just before, removed after.
- `contain: layout` is safe. `contain: paint` cuts off tooltips, menus and focus rings.
- Judge on the slowest phone you support.

## Forbidden

`transition: all` · an endless loop in view · a layout property animated · over 500 ms · a global reset called full coverage.
