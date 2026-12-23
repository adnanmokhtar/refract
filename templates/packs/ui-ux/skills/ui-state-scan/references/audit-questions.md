# Audit questions: accessibility, states, tokens, charts, visual

For a whole-project audit (`/frontend-audit` opens this file when the ui-ux pack is installed; `/design-review` holds the same classes).

**Order.** Read freely first and write down everything wrong. Then run the scripts, then put these questions to every item. A hit or a dash in a script's output is a line to answer, not a finding: **each one ends as a finding, or as safe with the line that makes it safe.** Report every confirmed finding at its own `path:line`; never let one good example answer for its siblings. With helpers, give each one the script rows of its own files.

## Run first

From the project root, `S=.claude/skills` (each script takes the root to read):

```bash
bash $S/ui-state-scan/scripts/ui-state-scan.sh .            # §16 lists every view with its missing states
bash $S/a11y-quick-check/scripts/a11y-quick-check.sh .      # §4a lists every field
bash $S/motion-audit/scripts/motion-audit.sh .
bash $S/design-token-audit/scripts/design-token-audit.sh .
python3 -I $S/design-token-audit/scripts/contrast.py .      # failing text and background pairs, every theme
bash $S/chart-encoding-audit/scripts/chart-encoding-audit.sh .
python3 $S/state-matrix/scripts/state-matrix-lint.py --repo=. --json   # each row is a finding as printed
```

No Bash: answer from the files, and say which of these did not run.

## State matrix files (any `## State matrix` under `ai/`)

- Does each surface have a row for loading, empty, error, partial, permission, offline and stale? One finding per missing row.
- Does each `n-a` say why it cannot happen, in three words or more?
- Does each proof exist: the file, and a test with that very title? Is it a test or a story, never the component?

## Every view that reads data (go down the §16 table)

- **Loading:** what shows before the answer? Nothing, or the empty text, is a finding. An async server page: `loading.tsx` or `Suspense`?
- **Empty:** with no rows, are there words and a next step, or a bare table, grid or frame?
- **Error:** does a failure say so, or look like an empty list, a zero or an endless loader? Follow the hook and the store: a `catch` that empties the list hides it from the view.
- **Way out:** does the error offer a retry, or a way back?
- **Partial:** when one of several reads fails, do the others stay? `Promise.all`, `useQueries` or one shared error flag blanks them all.
- **Refused:** does a 403 get its own words and no retry, as its siblings do?
- **Boundary:** does a throw while drawing reach an error boundary, `error.tsx` or the router's error page? One finding per app.
- **Not found**, and **refetch** that blanks or fails in silence?

## Every write

- Can it be sent twice (not disabled for the whole call)? Does a failure say so, keep the input and undo the optimistic change?
- **Offline:** does the write fail in silence or vanish while the screen says it is done? A failure must be told, or the write kept and sent later.
- **Unsaved changes:** does a form with edits warn before leaving, by link, back button and closed tab?
- Does a delete ask first or offer undo?

## Every field, control and message

- **Field:** `<label for>` equal to its `id`, a wrapping label, or an `aria-label`? A placeholder is not a name. Go down the §4a list, search and filter boxes too.
- **Message:** spoken (`role="alert"`, or a status region already on the page)? Is a field's error tied to it with `aria-invalid` and `aria-describedby`?
- Icon-only control with no name? A plain element with a click and no key? Outline removed? Image with no `alt`?
- **Target size:** a control under 24 × 24 px with another close by?
- **Drag:** is dragging the only pointer way? Up and down buttons or a menu pass; a keyboard sensor does not.
- Dialog: focus in, kept, Escape, returned? Tabs and menus: arrow keys and a state that changes?
- Paste blocked at sign-in? A field that navigates on change?

## Every layout and router

- **Zoom blocked:** `user-scalable=no`, `maximum-scale=1`, `userScalable: false`?
- **Sticky or fixed bar:** can it cover the control that has the focus (header, bottom bar, cookie notice)? Look for `scroll-padding` or `scroll-margin`.
- **Route change in a client router:** does focus move to the new page, or is its title announced? Next announces by itself; Vue Router, Angular and React Router do not.
- `lang` and `dir`, title per route, skip link, `left`/`right` in a right-to-left locale?

## Tokens and components

- **Contrast in each theme:** text 4.5:1, large text and control edges 3:1. Compute dark as well; a token with no dark value, or one that changed alone, is the usual fault. One finding per failing token, at the token's line.
- A raw colour, size, `z-index` or default-palette class where a token exists? A rebuilt system component? A token nothing reads?

## Motion

- A layout property (`width`, `height`, `top`, `left`, `margin`) in a `transition` or `@keyframes`?
- Moves by itself over 5 s with no pause? No reduced-motion branch? An endless loop?

## Charts

- Bars not from zero, size by radius, two value axes, a gap drawn as 0 or joined, colour as the only difference, series under 3:1, no unit, values only on hover, no text alternative?

## Pictures and long text

- Open **every** screenshot in the repo (visual baselines, `ai/design/`, docs): text cut off, overlapping or spilling, a raw translation key, a blank where data belongs, a wrong theme? Point to the picture and to the style that causes it.
- Long names, amounts and the longest locale: `truncate`, a fixed width or height, `nowrap` or `overflow: hidden` with no way to read the rest?

## Not a finding

A headless library, native element or shared wrapper already does it; the parent, layout or boundary draws the state; a disabled control or logo for contrast; an inline link for size. More: `.claude/templates/snippets/precedents/ui.md`.
