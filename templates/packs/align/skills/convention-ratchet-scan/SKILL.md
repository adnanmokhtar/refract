---
name: convention-ratchet-scan
description: "Use when asked whether a project's convention rules still hold: rules silenced with no real reason, baselines that grew or rules that were loosened, a package the shared config skips, a declared move to a new shape left half done."
kind: skill
pack: align
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: convention-ratchet-scan

CI stays green while a convention wears away: one disable, one larger baseline, one package config at a time. This page reads that machinery. A thing that cannot be compared is `blocked`, never clean.

## Run it

`RUN=<folder outside the repo> BASE=<older ref> bash <this folder>/scripts/convention-ratchet-scan.sh <root> [code-root …]`

- `BASE` defaults to the merge-base with the default branch. On that branch the base is HEAD itself: pass the last release tag. Without history pass `BASE_DIR=<a copy of the base tree>`.
- Group **4** first prints the directions the project declares. Put them in `OLD`, `NEW` and `SINCE` (one line per move: old shape as a pattern, new shape, the ADR's date) and run it again.

Group **N** feeds class **§N**; `AL-31` rows inside group 1 belong to §3. The files each stack keeps baselines and disables in: `references/lanes.md`.

No shell: search for `eslint-disable`, `stylelint-disable`, `noqa`, `nolint`, `biome-ignore`; open every `*suppressions*`, `*baseline*`, `*known-violations*`, `*ratchet*` file and each package's lint config; read the ADRs for "instead of" and "retired".

## When it is a finding

1. **The rule is a convention rule** declared at T1 or T2: imports, wrappers, naming, layers, tokens, copy. A correctness rule's disable is code-quality `suppression-scan`; a security rule's is security `sast-scan`.
2. **No reason covers it that resolves**: an ADR that exists and says this, a ticket in the tracker's own form, a `frozen-until` date still ahead.
3. **The comparison is real**: a base older than HEAD.
4. **The rule is live here**: not generated code, not another runtime with its reason written down.

## The classes

### 1. A convention rule silenced (AL-29)
Read every disable, line and file level. Is there a reason? Open the ADR or ticket it names. "legacy" or the same words on more than five disables of one rule is no reason: one row for the cluster. `see above` means the comment above. Remove the disable in a scratch copy: the rule fires (then the site is a wrapper or naming row too), or the disable is stale. LOW; MEDIUM for a whole file; **HIGH** only when it hides a permission, tenant or auth wrapper. Proof V406.

### 2. The baseline grew or a rule was loosened (AL-30)
For each baseline file, compare each file-and-rule count with the base, then the totals: a renamed file moves its key, the total stays. Read ceilings kept inside tests too (`const CEILING = 130`). Did any rule go from `error` to `warn` or `off`? A bump of boundaries or unicorn explains a jump only when the commit or an ADR says so. A raise with a reason beside it: Unconfirmed, with the question whether the project allows it. MEDIUM; the verdict becomes DRIFT. No base: `blocked (no base)`; base is HEAD: `NOT RUN (BASE == HEAD)`. Proof V395.

```
BAD:   lint-baseline.json  "src/tax/rates.ts": { "no-restricted-imports": 2 → 5 }
GOOD:  every count at head is at or below the base
```

### 3. A package the convention skips (AL-31)
For each package: does its config extend the shared one? Is a convention rule `off` there, or in its Python `extend-ignore`? Does CI lint its siblings and not it (`ci=partial`)? Is there a config file the installed tool no longer reads (an `.eslintrc*` beside a flat config on ESLint 10)? Another runtime with a written reason is fine. MEDIUM. Proof V390: the rule at `error` over that package, from a scratch config, counted.

### 4. A declared move left half done (AL-32)
Which ADR, ban message or `@deprecated` tag names a new shape? For each: which files still hold the old one? A file with **both** shapes is a finding, and so is a file added after the date that uses the old one (MEDIUM). A file wholly old is residue to ratchet, LOW. A frozen package waits for its date. A trend nobody declared is AL-02. No history: the trend is `blocked (history-blind)`, the count stands. Proof V395 and V391.

## Owners

A rule at `warn`, or one CI lints nowhere: `convention-oracle` §3. The violations a removed disable reveals: `wrapper-adoption-scan`, `naming-layout-scan`, ui-ux `design-token-audit`. A library port: `/migrate`. A version bump: `/upgrade-dep`. A sweep done two ways, or outside its hits (AL-33, AL-34): `align-sweep-gate.py` in `find-and-align`.

Large results: keep convention rules only, group by rule and reason (baselines by rule and file), growth first, then newest; read 30 groups. The rest is `Live, ratcheted (… — <baseline file>)` or `Live, unreviewed (k groups / n hits)`.

## Output

One line per finding, standing alone, opening with its full path:

```
src/tax/rates.ts:9  §1 AL-29 LOW  `eslint-disable-line no-restricted-imports`, no reason; oracle eslint.config.mjs:18 (T1). Removed: the rule fires. V406. Fix: remove it and use @acme/api.
```

Then all four classes: `checked (k → m)`, `N/A (no baseline, disable or declared move)`, `blocked (reason)` or `Live, …`.

## Stops

- Never run `--fix`, `--suppress-all`, `--suppress-rule`, `--prune-suppressions`, `depcruise --baseline` or `ruff --add-noqa`: each writes into the repo.
- Never "no growth" without a base. Never loosen a rule or remake a baseline to close a row (V408).
- No row without its line, the rule with its oracle, and the count or the reason read.
- Refute with `../../../../snippets/refute-before-report.md` § 10 and `../../../../snippets/precedents/align.md`. Alone: a second pass, tagged `self-verified`.
