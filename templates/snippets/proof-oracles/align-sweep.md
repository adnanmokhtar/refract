# Proof oracles: align, the sweep and value swaps

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Every fix row carries a **proof class**. **EQ**: the value is equal in every theme, within one property family, with one candidate; proven by a zero diff (V394, V396). **VC**, a visible change: proven only by an approved visual diff (V407). **FN**, a verb that adds a declared idiom: proven by a behaviour test (V401). An LLM judge may move a PASS to `pending-review`, never a FAIL to PASS.

- Run project-local binaries only, never `npx -y`; no `--cache`; Playwright writes to `--output=$RUN/pw`. A missing binary is `blocked (<tool> not installed)`; `rg` exit 2 is `blocked (rg exit 2)`.
- Never Omlet or Chromatic: their data leaves the machine.
- On ESLint 10 or later only flat config counts.
- Where a rule can say it, write the rule first with BAD and GOOD tests, run it on 5 to 10% of the sites, read every diff, then sweep.
- An align commit edits no test, snapshot, fixture or class lint config (V408).
- Before and after run on the same machine, fonts ready, transitions off.

Settled questions: [`../precedents/align.md`](../precedents/align.md).

## Harnesses

- **Sweep gate** (V391–V393, V398, V399, V408): `align-sweep-gate.py <oracle|approval|diffkind|lock-paths|scope|redetect|consistency|names|roundtrip|ratchet|lock-count|vacuous> --repo=. --base=<ref> --ledger=<md>` reads the ledger (the indented `- id:` form), `git diff -U0 <base>` and the run folder. It prints a TSV verdict per row and per run, exits 1 on any FAIL and 4 on NOT RUN or pending-review, and never writes into the repo.
  - `diffkind` rejects whitespace-only files (`git diff -w --ignore-blank-lines` empty) and AST-unchanged files (`difft --exit-code` when installed; its exit codes on 0.71 are [K?]; else a token-stream compare).
  - `names` uses `token-map.py --names`, package `exports` and the wrapper's prop types. For CSS, `stylelint-value-no-unknown-custom-properties` with `importFrom` the token file is the deterministic check when installed.
  - `vacuous` reads `matched N files` lines, or plants a canary in `mktemp -d` under `$TMPDIR`. dependency-cruiser and eslint-plugin-boundaries pass silently on patterns that match nothing.
- **Value equivalence** (V394, V396, V397):
  - V397 is static: `token-map.py --lookup <value> --family <f>` per theme, when the ui-ux pack is installed. Colour normalisation covers hex 3/4/6/8, `rgb()`, `hsl()`, named colours and `oklch()`. The oklch → sRGB precision is [K?]. raystack's migration (PR #757, 2026-04-30) accepted a value only at CIEDE2000 ΔE < 0.5 **and** a byte-identical 8-bit sRGB round trip. Without ui-ux, token rows are `N/A (owner pack ui-ux not installed)`.
  - V394: Playwright `page.evaluate` dumps the changed properties per route × theme, base vs head, on one host, after `document.fonts.ready`, with transitions off and colours canvas-normalised. `design-token-audit`'s `offToken` helper already normalises.
  - V396 is the no-browser path. With neither harness, V397 passing gives `[report-with-fix] (static EQ)`, and the runtime check stays Unconfirmed with its probe.
- **Visible change** (V407): Playwright `toHaveScreenshot` with `maxDiffPixels: 0`; the default `threshold` of 0.2 hides a 1-px snap. Take the baseline on the pre-rewrite commit and keep the diff images in `$RUN`. Never auto-approved, never under `--safe-only`.

## Class variants

### V391. Partial sweep: re-detect zero (V-00, every detector)

- every carrier the class takes: AL-05 values in a ternary, `??` or `||` branch, in `cn()` / `clsx()` / `cva()` arguments and in template literals (the `web-dashboard` hex sat in a ternary and a `prop: '#hex'` match missed it); AL-11 named, default, namespace, aliased, re-export, dynamic `import()` and `require()`; AL-29 line, next-line, block and file-level disables
- pass: the exact `detector_cmd` returns 0 at ledger sites and 0 new sites in the touched files

### V392. Out-of-scope edit: hunk scope (AL-34)

- churn in an untouched function; reordered imports; a formatting pass; a comment rewritten; a second hunk next to the hit line; an unchanged ledger hit line
- pass: every `-` line is a ledger hit ± the verb footprint (`replace-with-shared`: one import line; `rename`: the declaration plus the references the language server reported), every hit line changed, and no file is whitespace-only or AST-unchanged

### V393. Inconsistent resolution: one way per pattern (AL-33)

- **Proof**: each normalised before-value maps to one after-value across the run
- one literal to two tokens across files (`#d92d20` → `--color-danger` and `--color-error`); one value to two tokens of one family (`8px` → `--space-2` and `--gap-sm`); one raw prop to two wrapper props
- pass: each before-key has one after-value across the run, unless `token-map.py` declares the map context-keyed, and then only by role (text, background, border, graphic, shadow, padding, margin, gap)

### V394. Exact swap: computed-style zero diff (EQ token and wrapper rows)

- every shipped theme (light, dark, high-contrast); hover, focus and disabled states of the changed element; a shorthand holding the value (`border`, `box-shadow`, gradient stops); logical properties
- pass: each changed property's computed value is equal, base vs head, per route × theme

### V396. Exact swap without a browser: compiled-CSS zero diff

- CSS modules, global CSS, Tailwind 4 `@theme` output, and CSS-in-JS extracted at build
- pass: minified base and head CSS are equal after per-theme `var()` resolution (a token whose value differs is AL-06, not a pass)

### V397. Token value: round-trip (EQ token rows)

- **Value round-trip**: the new token resolves to the old literal byte-for-byte after normalisation, per theme and family
- hex 3/4/6/8, `rgb()` / `rgba()`, `hsl()`, `oklch()`, named colours; px vs rem; a token aliased through `{alias}` in DTCG; a value defined only under `[data-theme=dark]`
- pass: every pair round-trips in every theme and family; a cross-family or nearest-only pair is reclassified AL-06 (`precedents/align.md` § 27)

### V407. Visible change: recorded approval (VC rows)

- a snap to the nearest token; a wrapper whose defaults differ from the raw call's props; every route × theme that renders the site
- pass: the visual diff exists from a pre-rewrite baseline, and the ledger row carries `approval: <name>@<iso>`; without it the row stops at `pending-approval`

### V408. Oracle tampering: test-count and coverage floor (V-06, AL-34)

- a snapshot updated in the align commit; a weakened or removed assertion; an added skip; a lint config change for the class's rule; a test file excluded from collection
- pass: no such path is in the diff; test-method count and coverage at head ≥ base, and a coverage drop above 5 points is a hard fail (FreshBrew, arXiv 2510.04852)
