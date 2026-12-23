# Proof oracles: accessibility, names, ARIA, contrast, size and reflow

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Prove it on a **production build** driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus the state that shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible": automation finds part of the problem. Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Axe at route-state** (V88, V94, V97, V98, V101–V103, V142): One axe rule id has no violation node at the route-state, with the WCAG 2.2 tag set; `incomplete` nodes are listed, never dropped
- **Aria snapshot diff** (V94, V95): `toMatchAriaSnapshot` before and after the interaction shows the state change (`[expanded]`, `[selected]`, `[checked]`, `[pressed]`)
- **Media emulation** (V89, V98, V143): Under `reducedMotion: 'reduce'` no long animation runs; under `forcedColors: 'active'` the focus ring is still drawn

## Axe at route-state

`@axe-core/playwright` 4.13.0 on the production build (`vite preview`, `next start`, the deployed
preview). Reach the state first: open the dialog or menu, set the theme with
`page.emulateMedia({ colorScheme: 'dark' })`, the viewport, the locale: and wait for a locator that
proves the content rendered, never `networkidle`.

```ts
import AxeBuilder from '@axe-core/playwright';
const TAGS = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'];   // wcag22aa is what runs target-size
const r = await new AxeBuilder({ page }).withTags(TAGS).analyze();        // no .options() after .withTags()
expect(r.violations.filter((v) => v.id === 'button-name')).toEqual([]);   // assert the ONE rule the finding names
console.log(JSON.stringify(r.incomplete.map((i) => [i.id, i.nodes.length])));   // needs-review: listed in the finding
```

`.options()` replaces the whole option object and `.disableRules()` wipes rules enabled through it
(`precedents/ui.md` § 50): use one `.options({ runOnly, rules })` object, or `.withTags()` and at most
one `.disableRules()`. Assert the one rule id the finding names; a "zero violations" assertion fails
first on unrelated debt and proves nothing about this fix. Pin the axe version in the evidence:
4.13 changed issue counts.

## Geometry, reflow and media

- **Target size:** axe `target-size` (it runs only with `wcag22aa` in the tags) plus `boundingBox()`
  of every `getByRole('button' | 'link' | 'checkbox' | 'radio' | 'switch')` ≥ 24×24, or a 24 px circle
  centred on it that intersects no other target's circle. A 44 px house target is checked the same way
  and reported as the house rule.
- **Reflow:** `page.setViewportSize({ width: 320, height: 256 })`, then
  `document.documentElement.scrollWidth <= 321` and no text element's `getBoundingClientRect().right`
  past 320 outside a 2-D container. **Text spacing:** `page.addStyleTag` with
  `* { line-height: 1.5 !important; letter-spacing: .12em !important; word-spacing: .16em !important } p { margin-bottom: 2em !important }`;
  no text container with `overflow: hidden` then has `scrollHeight > clientHeight`. **Zoom:** axe
  `meta-viewport`. **Orientation:** the main content is visible at a portrait and a landscape viewport.
- **Motion:** `page.emulateMedia({ reducedMotion: 'reduce' })`, then
  `document.getAnimations().filter((a) => a.playState === 'running' && (a.effect?.getTiming().duration ?? 0) > 200)`
  is empty; with default motion a carousel exposes a pause control that stops it.

## Paste probe and clock fast-forward

Paste: grant clipboard permissions (Chromium), `navigator.clipboard.writeText('Pa55-word')`, focus the
field, `ControlOrMeta+V`, and assert `toHaveValue('Pa55-word')`; an OTP split input must accept the
whole code in its first box. Timing: `await page.clock.install()` before load, sign in,
`await page.clock.fastForward('14:40')`, assert a dialog with an extend action is visible before the
sign-out time, and that extending keeps the session.

## Class variants

### V88. Missing accessible name or label: role and label query, axe at route-state

- icon-only and glyph-only `<button>`; `<a href>` holding only an SVG; `<div role="button">`; `<input type="image">`; a design-system `IconButton`; a button inside a portal (scan it open); a tooltip used as the name; the dark-theme icon swap; the label in every locale (a missing key renders the key)
- inputs: placeholder as label, a visual label not associated, a design-system input, select, radio group (`fieldset` / `legend`), date picker, OTP split input; images: `<img>`, Next `<Image>`, `NuxtImg`, `ngSrc`, inline SVG, a linked image
- pass: `getByRole(role, { name })` / `getByLabel()` resolves one element; axe `button-name`, `link-name`, `image-alt`, `label` clean at the route-state; the visible label is contained in the name (2.5.3)

### V94. ARIA validity and widget state: axe at route-state, aria snapshot diff

- `aria-hidden` on a focusable or on its container, `role="presentation"` on a focusable, invalid role or attribute value, a positive `tabindex`, `role="button"` on `a[href]`
- state: tabs `[selected]`, disclosure `[expanded]`, switch and checkbox `[checked]`, toggle `[pressed]`, each on the SSR first paint and after hydration

### V97. Input purpose and accessible authentication: paste probe, axe at route-state

- **Proof**: A value pasted into a credential or OTP field arrives intact
- password, new password, OTP split input, email, phone, address, name fields; reveal-password toggle; a CAPTCHA step
- pass: paste works, the autocomplete tokens are present and valid (axe `autocomplete-valid`), no cognitive test without an alternative

### V98. Media and motion: media emulation, axe at route-state

- autoplay video and audio, carousel, parallax, smooth scroll, CSS and JS animation (Framer Motion, GSAP, Vue and Svelte transitions); video captions (axe `video-caption` is needs-review)

### V101. Contrast per theme: axe at route-state

- text in light and dark, hover, focus, active and visited states, placeholder, text over images and gradients (axe `incomplete`); non-text: input borders, focus ring, icons, chart series against their background (≥ 3:1, computed: axe has no rule)

### V102. Target size: geometry, axe at route-state

- **Proof**: Each target's box is ≥ 24×24 CSS px or meets the spacing exception
- toolbar icon buttons, table row actions, pagination, close "×", chips with remove, the mobile breakpoint

### V103. Reflow, zoom, text spacing, orientation: reflow probe, axe at route-state

- **Proof**: At 320 CSS px wide nothing scrolls horizontally outside a 2-D container; injected 1.4.12 spacing clips nothing
- 320 px, 200 % zoom (640 px of a 1280 layout), the 1.4.12 spacing injection, long German and Arabic strings, RTL; `user-scalable=no` / `maximum-scale=1`; a portrait-only lock
