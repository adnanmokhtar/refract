---
name: theming
description: "Pattern: how themes switch: semantic variables, no flash, tenants, what does not follow"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Theming

> **Hard rule.** Components read semantic CSS variables only. A theme is a `[data-theme]` or `[data-tenant]` block, set on `<html>`. No `<Button isDark />`, no bundle per theme.

The first theme always works; the second finds every value written down instead of named. [`dark-mode.md`](dark-mode.md) owns what the dark values should be.

## The token layer

Attributes combine on `<html>`: theme, tenant, density, `[data-contrast="high"]`. Keep the selectors flat, and remember the combined block:

```css
[data-theme="dark"]  { --color-brand: #5c85ff; }
[data-tenant="acme"] { --color-brand: #ff6b00; }
[data-theme="dark"][data-tenant="acme"] { --color-brand: #ff944d; }  /* lifted for dark */
```

A fallback in `var(--color-brand, #3366ff)` hides a missing token.

## No flash on load

A small inline script in `<head>`, **before** the stylesheet:

```html
<script>
  document.documentElement.dataset.theme = localStorage.getItem('theme')
    || (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
</script>
```

First visit: the system preference. After that the person's choice, in `localStorage` **and** on the server for signed-in people. The tenant comes from the request: the server writes `data-tenant` into the HTML.

A brand per tenant: about 10 values or fewer, a small `<style>` block from the server; fonts and more, one cached CSS file per tenant. Check the tenant's colour for contrast against light **and** dark.

## What does not read your tokens

- **A chart library** keeps colours, fonts and grid in its own config, and a canvas cannot read a CSS variable: pass real values and pass them again when the theme changes.
- **A component library's inside** keeps its own look until you override it (`:deep()`, its theme API).

These two are why a "fully themed" app still shows one odd filter bar and last year's chart.

## Migration path

1. List the literals with `design-token-audit`; group them by meaning ("secondary text", "border").
2. Define the tokens with today's light values and replace file by file, one change per feature.
3. Add the dark block, then the switch and the script.
4. Compare pictures per theme, language and main page; split a token that turned out to mean two things. Switch quickly and look for a flicker.
