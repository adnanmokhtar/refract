# Proof oracles: accessibility, keyboard, focus and announcements

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Prove it on a **production build** driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus the state that shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible": automation finds part of the problem. Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Keyboard path** (V87, V90, V92, V95, V96, V99, V100, V142): Tab reaches the control, Enter / Space activate it, Escape closes what it opened, focus returns to the trigger, nothing traps focus outside a modal
- **Aria snapshot diff** (V94, V95): `toMatchAriaSnapshot` before and after the interaction shows the state change (`[expanded]`, `[selected]`, `[checked]`, `[pressed]`)
- **Live-region presence** (V92, V93): The status region exists and is empty before the action and holds the message after it; a field error is the input's accessible description or error message
- **Media emulation** (V89, V98, V143): Under `reducedMotion: 'reduce'` no long animation runs; under `forcedColors: 'active'` the focus ring is still drawn

## Keyboard path

```ts
const seen: string[] = [];
for (let i = 0; i < 2 * (await page.locator('a,button,input,select,textarea,[tabindex]').count()) + 5; i++) {
  await page.keyboard.press('Tab');
  seen.push(await page.evaluate(() => { const e = document.activeElement as HTMLElement | null;
    return e?.dataset.testid ?? `${e?.tagName}:${(e?.textContent ?? '').trim().slice(0, 30)}`; }));
}
expect(seen).toContain('refund-close');                                 // reachability: fails first on a clickable div
await page.getByTestId('refund-close').focus(); await page.keyboard.press('Enter');
await expect(page.getByRole('dialog')).toBeHidden();                    // activation by keyboard
```

Overlays: open with the keyboard; Tab `2 × focusables` times and assert
`dialog.contains(document.activeElement)` after each press; `Escape` closes;
`await expect(trigger).toBeFocused()`. A trap is the last `2k` entries cycling inside a subtree that
is not an open modal. Route change: navigate by clicking a link (never `page.goto`), then
`await expect(page).toHaveTitle(/Orders/)` and assert focus is on the new `h1`, `main` or `body`:
not on the removed link.

## Focus-visible delta

Focus the element by keyboard until `toBeFocused()`, capture a clip 4 px larger than its box, blur,
capture again: the two images must differ. Repeat under
`page.emulateMedia({ forcedColors: 'active' })`, where a `box-shadow`-only ring disappears. The
computed-style form compares `outline-style`, `outline-width` and `box-shadow` between the two states.

## Obscured rect

For every element the keyboard path visits, sample `document.elementsFromPoint()` at its centre and
four inset corners; it fails 2.4.11 when **every** sample's top element is a `position: fixed` or
`sticky` element that neither is nor contains it. Partial cover is AAA 2.4.12. Repeat with the
cookie banner and the chat bubble open, and at the mobile viewport.

## Live-region presence

```ts
await expect(page.getByRole('status')).toHaveCount(1);   // the region exists BEFORE the action
await expect(page.getByRole('status')).toBeEmpty();
await page.getByRole('button', { name: 'Save' }).click();
await expect(page.getByRole('status')).toHaveText(/saved/i);
// field errors: association, not just text on screen
await expect(page.getByLabel('Email')).toHaveAttribute('aria-invalid', 'true');
await expect(page.getByLabel('Email')).toHaveAccessibleErrorMessage(/required/i);   // or toHaveAccessibleDescription
```

A region mounted together with its text fails the first assertion. That is the defect the test
proves. `@guidepup/virtual-screen-reader` 0.33.0 (`spokenPhraseLog()`) is the CI-able announcement
oracle when the team wants the spoken text; real VoiceOver / NVDA through `@guidepup/guidepup` belongs
in a nightly macOS / Windows job.

## Injected violation

The gate-integrity oracle. Add one known violation the gate must catch: an unnamed icon button on a
test-only route, or a story with `parameters.a11y.test: 'error'` and a missing label: and run the
project's own a11y gate command unchanged. It must exit non-zero. It fails first when the gate is
neutered: a broad `disableRules`, `.exclude('main' | 'body')`, an `includedImpacts` filter, a
Storybook `a11y.test` of `'todo'` or `'off'`, contrast checked only in jsdom, or no `wcag22aa` tag.

## Class variants

### V87. Non-semantic control: keyboard path

- `div`, `span`, `li`, `td`, `img` with a click handler; a handler supplied through spread props; Vue `@click.stop`; Svelte 5 `onclick` and Svelte 4 `on:click`; Angular `(click)` with a half fix (`(keydown.enter)` but no Space); touch-only handlers
- pass: Tab reaches it, Enter and Space both activate it, `toHaveRole('button' | 'link')`; or it became a native `<button>` / `<a href>`

### V89. Focus indicator removed: focus-visible delta, media emulation

- **Proof**: The keyboard-focused element differs from its blurred render, in normal and forced-colours modes
- every variant of Button, Link and Input; light, dark, forced-colours and `contrast: 'more'`; inside a card with `overflow: hidden` that clips the ring
- pass: a visible delta in every mode

### V90. Overlay focus: keyboard path

- dialog, drawer, menu, popover, combobox list; a nested dialog; an embedded editor that captures Tab
- pass: focus moves in on open, stays inside a modal, Escape closes, focus returns to the trigger

### V91. Focus obscured: obscured rect

- **Proof**: No focused element is entirely covered by a `fixed` / `sticky` element
- sticky header, sticky footer CTA, cookie banner open, chat bubble, mobile viewport

### V92. Route change: keyboard path, live-region presence

- link click, programmatic navigation after a submit, back and forward, a query-only change, the 404 route
- pass: the title changes, focus lands on the new heading or `main`, the announcer text changes (or the framework's built-in announcer is present, `precedents/ui.md` § 27)

### V93. Status and error messages: live-region presence

- toast, inline "Saved", cart count, search result count, form result, offline banner; the first and a repeated identical message
- field errors: client-side on blur, server-side 422 after submit, a field on a later wizard step; focus moves to the first invalid field or an announced summary

### V95. Composite widget keyboard model: keyboard path, aria snapshot diff

- tabs (arrows, Home / End, roving `tabindex`), menu (arrows, Escape returns focus), combobox (`aria-activedescendant`, listbox options), listbox, grid, tree, radio group; in LTR and RTL (arrow direction flips)

### V96. Dragging movement: keyboard path

- sortable list, kanban, slider, resizable panel, map pin, file drop zone
- pass: the same result with single clicks (move buttons or a menu) **and** with the keyboard; a keyboard sensor alone does not satisfy 2.5.7

### V99. Hover and focus content: keyboard path

- custom tooltip, hover card, mega-menu; triggered by hover **and** by focus
- pass: Escape dismisses without moving focus, the pointer can move onto the content, it stays until dismissed or no longer relevant (1.4.13)

### V100. Context change on input and timing: keyboard path, clock fast-forward

- a `select` that navigates on change, a field that submits on input, focus that opens a window; session timeout, idle sign-out, `meta refresh`
- pass: ArrowDown in the select changes no URL until an explicit action; a warning with extend appears before sign-out

### V104. The a11y gate neutered: injected violation

- **Proof**: A known violation added to the page turns the project's a11y gate red
- broad `disableRules`; `.exclude('main' | 'body')`; `includedImpacts`; Storybook `a11y.test` not `'error'`; jsdom-only contrast; no `wcag22aa`; `.options()` after `.withTags()`; a lint suppression with no reason
