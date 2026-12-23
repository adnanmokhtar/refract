# Measured from the render

Two checks for `ui-design-sweep` that source code cannot answer: a background is inherited, a shadow disappears, a control's height comes from padding, line height and border. They deepen verbs 12 and 7; there is no 20th verb. With no browser they are `NOT RUN`, never `pass`. `scripts/measure.ts` runs them (§ E). Every exclusion below was added after a false finding on a real 65-route app.

## A. Floating surface (verb 12, `lift-contrast`)

A white card on a `#f8fafc` page is 1.04:1. It passes every text check, and nobody can see where it begins. The same happens to panels, dialogs, popovers and sticky headers.

**A finding when all three cues fail together:**

- no border or outline at 3:1 against the fill beside it, **and**
- no shadow that can be seen at 100 % zoom, **and**
- a step under **1.2:1** to the fill just outside its edge.

One cue graded alone gives false findings: a repaired card read 1.22:1 with a 1.25:1 border and was clear, because shadow and step work together.

**Steps**

0. Skip boxes that fill the screen (95 % of the width and 90 % of the height): the page ground is not a container.
1. Compare with the **nearest painted ancestor**, not the page. A box whose fill equals its ancestor's is layout, not a surface: skip it.
2. Compute the ratio. All three cues absent: floating.
3. Fix with what the project has, in this order: border token, shadow token, surface-step token. Never a new grey; no token is verb 2, `extract-token`.
4. Fix the **role**, so every container of that kind changes together.

Fix the edge, never darken the page behind it: that turns the palette muddy and costs the brand colour its own contrast.

**Verify:** sample again at 100 % zoom **and in dark**, where a light-theme shadow vanishes; no text contrast got worse. WCAG 1.4.11.

## B. Control sizes in one row (verb 7, `tighten-rhythm`)

A 38 px input beside a 42 px button passes the spacing grid and the target floor, and the row still looks broken.

**Compare inside a class only.** Equal height for everything is the wrong goal; it stretches a switch.

| Class | Height comes from |
|---|---|
| Text entry: input, select, combo box, date | the control-height scale |
| Action: button, segmented control, trigger | the same scale |
| Binary: switch, checkbox, radio | its own size; compared with its own class |
| Icon only: icon button, avatar, badge | a square on its own step |

**A finding when**

- same class, heights differ by **2 px or more** and are not both declared steps; or
- same class and same role (two buttons), heights differ at all; or
- any two controls, vertical centres differ by 2 px or more. That is alignment, with another fix.

**A row needs all three:** the same landmark (`nav`, `aside`, `header`, `main`, `footer`, dialog), centres within 6 px, and a gap under 64 px. Height on the screen alone pairs a sidebar item with a button across the page.

**Not a finding**

- a composite control measured at its inner field: measure the wrapper with the border (tag input, combo box, date picker);
- a logo made as a button; controls in table cells;
- a declared large variant; any height difference between classes.

**Steps:** group by row from the render, split by class, snap each class to the step its main role already uses, and fix at the **wrapper**. Between classes touch only the centres, with `align-items`, never with padding. No height scale declared: verb 2, and stop.

**Verify:** at every breakpoint, one height per class and centres within 1 px. When a smaller step falls under 24 × 24, the floor wins and the row goes up.

## C. Moving through a single-page app

Do not `goto` each route. A full load wipes an in-memory session and signs in again each time, so a limit on the refresh call turns the sweep into a login wall: 56 of 65 routes blocked, against 0 with in-app navigation. Load the first route, then push the rest through the app's own history. When most routes are blocked, suspect the harness before the app.

## D. What to expect

On that 65-route app the final answer was **zero** real control-size findings; the first version reported 28, all false. Expect false findings on a new app, and add each new exclusion here with its measurement.

## E. The module: `../scripts/measure.ts`

Needs only `@playwright/test`. Copy it beside a spec in the project's test root (installed at `.claude/skills/ui-design-sweep/scripts/measure.ts`). Proof recipes V145 and V146: [`proof-oracles.md`](../../../../../snippets/proof-oracles.md) § Accessibility and UI states. Refutations: [`precedents/ui.md`](../../../../../snippets/precedents/ui.md) § 98–101.

| Export | Does | Returns |
|---|---|---|
| `floatingSurfaces(page, theme)` | § A steps 0 to 2 | `floating` rows, and `review` rows (a shadow is declared but fainter than 0.05: look at the picture) |
| `controlRows(page, { steps, controlClass })` | § B | `same-role`, `size` and `centre` rows, with `scale: declared` or `none` |
| `navigateInApp(page, path, opts)` | § C: clicks a link, else `pushState` | `in-app`, or `full-boot` when the router ignored it |
| `sweep(page, routes, opts)` | all of it, § A once per theme | rows per route, and `routes N = scanned a + blocked b · navigation: in-app x, full-boot y` |

```ts
// <test-root>/ui-measure/measure.spec.ts, with measure.ts copied beside it
import { test } from '@playwright/test';
import { sweep } from './measure';

test('measured from the render', async ({ page }) => {
  const routes = ['/', '/orders', '/settings'];                       // from the route inventory; the first one loads the app
  const { results, summary } = await sweep(page, routes, {
    ready: (p, route) => p.getByTestId(`page${route.replace(/\W+/g, '-')}`).waitFor(), // THIS route's own marker
    loginPath: /\/login(\?|$)/,
    themes: ['light', 'dark'],
    applyTheme: async (p, theme) => { await p.evaluate(t => { document.documentElement.dataset.theme = t; }, theme); },
    steps: { text: [32, 36, 40], action: [32, 36, 40] },            // the declared control-height scale, if any
  });
  console.log(summary);
  await test.info().attach('measure.json', { body: JSON.stringify(results, null, 2), contentType: 'application/json' });
});
```

Run it with a signed-in `storageState` and the project's `baseURL`.

- **`ready` must be specific to the route.** A marker every route shares passes on the previous page.
- A row is a candidate: judge it with the picture. `scale: none` on a `size` row means verb 2.
- A container with a background image or gradient is skipped, not passed. Text contrast, focus rings and target size belong to `a11y-scan` §3 to §5.
