---
name: wrapper-adoption-scan
description: "Use when asked whether code uses the shared wrappers and helpers the project declares, before a clean-up or a release: raw or banned imports, a second copy of a named helper, imports deep into another package, a missing required prop or permission gate."
kind: skill
pack: align
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: wrapper-adoption-scan

A wrapper adds something the caller forgets: auth on a request, a focus ring, a role check, one way to round. A file that goes around it still passes its tests. This page finds those files. It never decides which wrapper a project *should* have.

## Run it

1. `RUN=<folder outside the repo> bash <this folder>/scripts/wrapper-adoption-scan.sh <root> [code-root …]`. It builds the oracle map when `$RUN/oracle` is empty.
2. The script knows only what lint configs ban. Read `ai/conventions.md`, the ADRs and the design-system docs, write what **they** reserve into `$RUN/wa/`, tab-separated, and run it again:

| File | Columns |
|---|---|
| `wrappers-t2.tsv` | raw module or global · wrapper (empty for a ban) · `module` or `global` · source `doc:line` · quote · scope globs · ignore globs |
| `helpers.tsv` | helper name · its one file · source |
| `props.tsv` | component · required prop · source |
| `gates.tsv` | regex of what must be gated · gate component · source |

Each row prints as site, class, oracle, code, note; the note says when a lint rule is `off here`. Group **N** feeds class **§N**; group 1 also prints the §5 rows. `NOT-FILLED` or `blocked` means that class was not looked at. Per-stack tools, and what no search sees: `references/lanes.md`.

A small tree: read every file instead, and ask the five questions of each import block and each component.

No shell: search each banned module name in every import form (named, default, `require`, dynamic `import()`, re-export, Python `from x import y`), each helper name as a definition, and each gated verb.

## When it is a finding

All four:
1. **It is declared**: a lint rule at `error` that covers this file, or a line a person wrote (T2). A generated line (T2g) makes every site Unconfirmed behind one question per rule. "Everyone else uses it" is not a declaration.
2. **The site is live and in scope.** Read the rule's `files`, `ignores` and the doc's own words ("in the admin app").
3. **No exception covers it**: the wrapper's own file, story, test or adapter; a type-only import; a suppression whose reason resolves; an ADR; a thing the wrapper cannot do (a wrapper gap, for `/unify-surfaces`).
4. **The quote resolves** (V389).

## The classes

### 1. Raw primitive where the wrapper exists (AL-11)
For each reserved module or global: who imports it outside the wrapper? Does the wrapper offer everything this site uses? Does the swap change a default (retry, timeout, locale, base URL)? Same defaults: **EQ**; else **VC**, shown in a table (V407). MEDIUM; **HIGH** when the wrapper carries auth, tenant or permission. Proof V400: imports outside the exempt files are 0. Fix `replace-with-shared`.

### 2. A second copy of a named helper (AL-13)
For each helper the docs name: is it defined anywhere else, under any name? A re-export or a thin call is not a copy. Try both on the inputs this site passes, with rounding, locale, time zone and empty. **They agree**: MEDIUM, `dedupe`, V403. **They differ**: it is a wrong number, not style: hand it to code-quality `duplication-scan` §1. A copy in another runtime that cannot import the helper is reported there too, never deduped.

### 3. Deep import past a package's entry (AL-14)
Does the path reach inside another package past its `exports`? A subpath `exports` lists is public. The package's own tests and tools may. MEDIUM; LOW inside one team's package. Proof V404. Fix: import from the entry.

### 4. Required prop or gate missing (AL-15)
For each declared prop: is it on every use? Read a spread before you call it missing, and the wrapper's default. For each declared gate: does the action render outside it? Look at every button and menu item that deletes, refunds, voids or revokes, and its icon twin. A route guard or a higher-order wrapper may already gate it: read the route. MEDIUM for a prop, **HIGH** for a gate. Proof V401: render as the role that must not see it; it shows. Fix `add-gate`, class FN.

```
BAD:   <MenuItem onSelect={() => voidInvoice(id)}>        ai/conventions.md:71 "Void actions sit inside `<Allow>`"
GOOD:  <Allow to="invoices.void"><MenuItem …/></Allow>
```

### 5. Banned or unlisted library (AL-22)
Does a value import name a library a rule bans, or one an allowlist leaves out ("state: X only")? The adapter around an allowed library, and a shim an ADR dates, are exempt. MEDIUM. Proof V400.

## Owners

A native element where a design-system one exists (AL-12): ui-ux `design-token-audit` §6. A ban whose scope is a **layer** ("domain imports no framework"): AL-20, code-quality `architectural-diagnosis` §1. A missing accessible name: frontend `a11y-code-scan`, unless the wrapper itself requires the label prop. A raw call with no error path: code-quality `error-handling-scan`. A suppression of these rules: `convention-ratchet-scan` §1. Pack not installed: `N/A (owner pack <x> not installed)`.

Large results: group by rule and module, one decision per group, permission wrappers first, then newest files; read 30 groups. The rest is `Live, unreviewed (k groups / n hits)`, or `Live, ratcheted (…)` with a baseline.

## Output

One line per finding, standing alone, opening with its full path:

```
apps/web/src/billing/export.ts:4  §1 AL-11 MEDIUM  imports `request`; oracle lint/rules.mjs:18 no-restricted-imports "use @acme/net" (T1). The wrapper covers it. V400 1 → 0. Fix: replace-with-shared. EQ.
```

Then all five classes: `checked (k → m)`, `N/A (nothing declared)`, `blocked (reason)` or `Live, …`. For the ledger each row also carries `oracle`, `al_class`, `detector_cmd` (the search narrowed to its rule) and `proof_class`.

## Stops

- No row without an oracle that resolves: it is dropped and counted as AL-01.
- Never infer a wrapper, helper, prop or gate from how often it is used.
- Read-only: never `--fix`, never `npx -y`; writes only under `$RUN`.
- High rows need a second reader: `../../../../snippets/refute-before-report.md` § 10, `../../../../snippets/precedents/align.md`. Alone: a second pass, tagged `self-verified`.
