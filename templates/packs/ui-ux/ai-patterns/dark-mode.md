---
name: dark-mode
description: "Pattern: Dark Mode"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Dark Mode

> **Hard rule.** Dark is a second **theme**, not a filter and not a component prop. Four things need their own answer in it: depth, brand colours, pure black and white, and images.

[`theming.md`](theming.md) owns how themes switch (tokens, `[data-theme]`, saving the choice, no flash). This file owns what the dark **values** should be.

**Use it** for chat, video, reading, developer or night use, when semantic tokens exist. **Not** for a page read for a minute, or while components hold hex values: move those to tokens first (`theming.md` § Migration path).

**Before you start, cite `path:line` for:** the token file, one component that uses `var(--token)`, the script that prevents the flash, and visual tests that run **both** themes. Missing one: add it in the same change. Contrast is computed per theme; a pass in light says nothing about dark.

## What changes in dark

**1. Depth turns round.** A shadow is invisible on a dark page. Higher surfaces get **lighter**, with a thin light edge:

```css
:root {
  --color-bg-base: #ffffff;  --color-bg-elevated: #ffffff;
  --shadow-md: 0 1px 3px rgb(0 0 0 / 0.1);
}
[data-theme="dark"] {
  --color-bg-base: #0b0f17;  --color-bg-elevated: #1f2937;   /* dialogs: lighter than the page */
  --shadow-md: 0 0 0 1px rgb(255 255 255 / 0.06);            /* a lit edge, not a cast shadow */
}
```

Components name the role (`--color-bg-elevated`), never a step (`gray-200`).

**2. Brand colours need a second value.** A strong hue glares on dark. Lift its lightness, lower saturation a little, and check it on the real dark background. The same for hover, success, danger and the focus ring.

**3. Avoid `#000` with `#fff`.** Text can glow and OLED screens can smear. Start near black and near white (`#0b0f17`, `#f5f7fa`) and judge on a real phone in a dark room.

**4. Images do not follow the theme.**
- Logo: a dark version, chosen by the same `[data-theme]`, not only by the system preference.
- SVG: `currentColor`.
- A picture with a white background: a dark version or a transparent export.
- Code blocks: a real dark syntax theme.

## Cost

Every new colour is decided twice, raster images double, and so do the visual tests. Do not ship dark without accepting that.

## Common mistakes

- `filter: invert(1)` on `<html>`: it ruins photos and brand colours.
- The light shadows kept, so everything is flat; a dialog darker than the page, so it looks like a hole.
- One brand value for both themes.
- A token added to light only: it keeps its light value in dark.
- The system preference as the whole feature: people need their own saved choice.

## Testing

Each story or route in both themes; contrast per theme (disabled and muted text fail first); per tenant when tenants bring a colour.

Sources: [Material 3 colour roles](https://m3.material.io/styles/color/roles), [Apple HIG dark mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode).
