---
name: theming
description: "Pattern: Theming"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Theming

> **Hard rule.** Components read semantic CSS variables only. A theme is a `[data-theme]` or `[data-tenant]` block, set on `<html>`. No `<Button isDark />`, no bundle per theme.

The first theme always works; the second finds every value written down instead of named. This file owns **how** themes switch; [`dark-mode.md`](dark-mode.md) owns what the dark values should be.

**Use it** for light and dark at run time, a brand per tenant, or high contrast. **Not** for one theme with no plan for a second.

**Before a new variant, cite `path:line` for:** the token file, the script that prevents the flash, where the choice is saved (server too, for signed-in people), and visual tests per theme.

## The token layer

```css
:root {
  --color-bg-base: #ffffff;  --color-text-primary: #111827;
  --color-brand: #3366ff;    --color-border: #e5e7eb;
}
[data-theme="dark"] {
  --color-bg-base: #0b0f17;  --color-text-primary: #f5f7fa;
  --color-brand: #5c85ff;    --color-border: #2d3748;
}
[data-tenant="acme"] { --color-brand: #ff6b00; }
[data-theme="dark"][data-tenant="acme"] { --color-brand: #ff944d; }  /* lifted for dark */

.button-primary { background: var(--color-brand); color: var(--color-bg-base); }
```

Attributes combine on `<html>`: theme, tenant, density, contrast. Changing one restyles the page; no component listens. Keep the selectors flat.

## Persistence

First visit: the system preference. After that: the person's choice, in `localStorage` **and** on the server for signed-in people, so it follows them.

## No flash on load

A small inline script in `<head>`, **before** the stylesheet:

```html
<script>
  document.documentElement.dataset.theme = localStorage.getItem('theme')
    || (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
</script>
```

The tenant comes from the request: the server writes `data-tenant` into the HTML.

## A brand per tenant

- About 10 values or fewer: a small `<style>` block from the server.
- Fonts and more: one CSS file per tenant, cached, refreshed on save.

Check the tenant's colour for contrast against light **and** dark.

## Accessibility variants

`[data-contrast="high"]` as one more block. Setting the duration tokens to near zero under reduced motion is a start only; it does not reach JavaScript (`motion.md` § Accessibility).

## What does not read your tokens

- **A chart library** keeps colours, fonts and grid in its own config, and a canvas cannot read a CSS variable: pass real values and pass them again when the theme changes.
- **A component library's inside** keeps its own look until you override it (`:deep()`, its theme API).

These two are why a "fully themed" app still shows one odd filter bar and last year's chart.

## Common mistakes

- A hex in a component. A fallback in `var(--color-brand, #3366ff)`: it hides a missing token.
- A colour added to one theme only.
- The theme called `darkMode` in code and `dark` in CSS.
- Saved in `localStorage` only.

## Migration path

1. List the literals with `design-token-audit`; group them by meaning ("secondary text", "border").
2. Define the tokens with today's light values.
3. Replace file by file, one change per feature.
4. Add the dark block, then the switch and the script.
5. Compare pictures per theme; split a token that turned out to mean two things.

## Testing

Pictures for themes × languages × the main pages; an accessibility check per theme; switch quickly and look for a flicker.
