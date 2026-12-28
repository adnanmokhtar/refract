---
name: dark-mode
description: "Pattern: what the dark values should be: depth, brand colours, near-black, images"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Dark Mode

> **Hard rule.** Dark is a second **theme**, not a filter and not a component prop. Contrast is computed per theme; a pass in light says nothing about dark.

[`theming.md`](theming.md) owns how themes switch. While components hold hex values, move those to tokens first (its § Migration path). It ships with the script that prevents the flash and visual tests in **both** themes.

## What changes in dark

**1. Depth turns round.** A shadow is invisible on a dark page. Higher surfaces get **lighter**, with a thin light edge; a dialog darker than the page looks like a hole.

```css
[data-theme="dark"] {
  --color-bg-base: #0b0f17;  --color-bg-elevated: #1f2937;   /* dialogs: lighter than the page */
  --shadow-md: 0 0 0 1px rgb(255 255 255 / 0.06);            /* a lit edge, not a cast shadow */
}
```

Components name the role (`--color-bg-elevated`), never a step (`gray-200`).

**2. Brand colours need a second value.** Lift the lightness, lower saturation a little, and check it on the real dark background; the same for hover, success, danger and the focus ring.

**3. Avoid `#000` with `#fff`:** text glows and OLED screens smear. Start near `#0b0f17` and `#f5f7fa`.

**4. Images do not follow the theme.** A dark logo chosen by the same `[data-theme]`, not only by the system preference; SVG in `currentColor`; a transparent export for a picture on white; a real dark syntax theme for code. Never `filter: invert(1)` on `<html>`.

## What gets missed

- A token added to light only keeps its light value in dark. Disabled and muted text fail contrast first, and so does a tenant's own colour.
- The system preference as the whole feature: people need their own saved choice.
- Every new colour is decided twice, and raster images and visual tests double. Say so before you start.
