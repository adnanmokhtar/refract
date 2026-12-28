# Proof: computed-style token conformance

For §1 to §4, §8 and §10 at scale: Playwright on a production build, each route × theme, once the route's own content marker is visible. Whatever styling technique produced a colour, the browser computed it.

```ts
// Resolve the palette from the tokens, normalise every colour through a 1×1 canvas so hex, rgb() and oklch() compare equal,
// then sample what actually rendered. Run once per theme; diff the two runs for the theme-flip variant.
export const offToken = (page: Page, tokens: string[], scale: number[]) => page.evaluate(({ tokens, scale }) => {
  const cx = document.createElement('canvas').getContext('2d', { willReadFrequently: true })!;
  const norm = (c: string) => { cx.clearRect(0, 0, 1, 1); cx.fillStyle = '#000'; cx.fillStyle = c; cx.fillRect(0, 0, 1, 1); return cx.getImageData(0, 0, 1, 1).data.join(','); };
  const root = getComputedStyle(document.documentElement);
  const palette = new Set(tokens.map((t) => root.getPropertyValue(t).trim()).filter(Boolean).map(norm));
  const out = new Map<string, { n: number; sel: string }>();
  const add = (k: string, el: Element) => { const r = out.get(k); if (r) r.n++; else out.set(k, { n: 1, sel: el.tagName.toLowerCase() + (el.id ? '#' + el.id : '') + '.' + [...el.classList].slice(0, 3).join('.') }); };
  for (const el of document.querySelectorAll('body *')) {
    const r = el.getBoundingClientRect(); if (!r.width || !r.height || el.closest('svg, iframe')) continue;
    const s = getComputedStyle(el);
    for (const p of ['color', 'background-color', 'border-top-color', 'outline-color'] as const) {
      const v = s.getPropertyValue(p); if (!v || /^rgba\(0, 0, 0, 0\)$|transparent/.test(v) || (p !== 'color' && v === s.color)) continue;
      if (!palette.has(norm(v))) add(`${p}: ${v}`, el);
    }
    for (const p of ['padding-top', 'padding-left', 'margin-top', 'gap', 'font-size', 'border-top-left-radius'] as const) {
      const px = parseFloat(s.getPropertyValue(p)); if (px > 1 && !scale.includes(px)) add(`${p}: ${px}px`, el);
    }
  }
  return [...out].map(([value, r]) => ({ value, ...r })).sort((a, b) => b.n - a.n);
}, { tokens, scale });
```

**Fails first:** before the fix the literal's value (or off-scale px) is in the list with the candidate's selector; after it the value is gone and nothing new appeared.

**Theme flip:** run in light and dark. An element whose colour is the same in both, while the tokens it should use differ, is the strongest §1 and §8 evidence.

Translucent tokens (`color-mix`, alpha) come out composited on the canvas's black ground: compare like with like, and treat ±1 per channel as rounding. In [`proof-oracles.md`](../../../../../snippets/proof-oracles.md) § Accessibility and UI states: *Token conformance* (V141; the full `offToken` helper is here) and, for §6, *Behavioural diff vs the DS component* (V142).

**A fix must survive every way in:** a local SCSS variable, CSS-in-JS, an inline style, an arbitrary value, the default palette, an SVG `fill`, raw-scale theme access, the token's dark variant, and the control's hover, focus and disabled states.
