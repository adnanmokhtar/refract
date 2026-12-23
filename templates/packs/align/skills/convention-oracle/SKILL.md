---
name: convention-oracle
description: "Use when asked which conventions a project really declares, before anyone enforces them: builds the map of written and linted rules, drops findings that cite none, and reports split habits, rules nothing enforces and docs the code left behind."
kind: skill
pack: align
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: convention-oracle

Align enforces what the project **already declares**. So one question comes before any site is read: where is this written, and how strongly? Every other align detector reads this skill's map.

## Run it

`RUN=<folder outside the repo> bash <this folder>/scripts/convention-oracle.sh <root> [code-root …]`

Group **0** builds `$RUN/oracle/`: `rules.tsv`, `docs.tsv`, `wrappers.tsv`, `exports.tsv`, `versions.tsv`, `gates.tsv`, `ci.tsv`, `specs.tsv` (tests that assert a shape), `exceptions.tsv`, `ages.tsv`. Groups 1 to 4 feed **§1** to **§4**. Group 1 checks the citation of every row in `$RUN/candidates.tsv` (`id`, `site`, `oracle`), so run it again once the other detectors have written theirs. `blocked` and `NOT RUN` mean nobody looked. `oracle-map exit 2` stops the whole run: there is no map.

What each stack's config declares, how to resolve it, and version traps: `references/lanes.md`, opened when a `gates.tsv` line or a stack is unfamiliar.

No shell: read every lint and style config, the CI file, `ai/conventions.md`, `ai/architecture.md`, `ai/modules.md`, `ai/glossary.md`, the ADRs, CONTRIBUTING and `CLAUDE.md`, and list each rule with its line and its tier.

## The tiers

| Tier | Where it is written | What it can produce |
|---|---|---|
| **T1** `enforced` | a lint, layer, naming or compiler rule at `error`, in a scope CI lints (no CI file: `ci=unknown`, still T1); a structural test CI runs | a finding at a site |
| **T1-warn**, **T1-noci** | the same rule at `warn`, or in a scope no CI job lints | AL-03 against itself; its sites are findings only when a T2 line says it too, else Unconfirmed |
| **T2** `written` | the `ai/` docs outside `refine-enriched` markers, accepted ADRs, CONTRIBUTING, design-system docs, the glossary | a finding, plus AL-03 when no T1 rule backs it |
| **T2g** `generated` | inside `refine-enriched` markers; `[inferred:]`, `[unconfirmed]`, `[SAMPLED`; `.claude/codebase-profile.md`, `_extracted-*.md`, `_refine-extract.md` | a proposal: every site Unconfirmed behind **one** line per rule, "confirm `<doc:line>`" |
| **contested** | `[CONTESTED: …]`, anything under `## Unsettled conventions` | AL-02 only, even when another doc names a side |
| `off`, `inactive` | a rule at `off`; an ADR proposed, rejected or superseded | no convention |

Before trusting the map: does the tier count match what the docs say? A `static!=resolved` line (a preset, a spread, an imported value) means rules are missing until the project's own tool prints its config. A rule that matched 0 files (`vacuous`) proves nothing. A history where nearly every file has one first date is an import: treat it as blind.

## The classes

None of these is ever High.

### 1. Invented convention (AL-01): the row is dropped and counted
Is the quote copied from the cited file, or paraphrased? Is the rule id in a config that covers this site, and not `off`? Is the cited line T2g? Then keep the row as Unconfirmed. A majority, at any share, is not a declaration. Print `AL-01: k candidate rows dropped (of n)`. Proof V389.

```
BAD:   src/forms/address.tsx:3   oracle: "forms should be controlled"           (written nowhere)
GOOD:  src/forms/address.tsx:12  oracle: ai/conventions.md:52 "Forms bind through `useAppForm`"
```

### 2. Split with no declared winner (AL-02): a report, 0 ledger rows
For each thing done two ways (file case, hook shape, error message, props declaration): is it a real split, or two contexts (server and client, tests and code, a frozen package)? Contested anywhere: `contested, ask (<source>)`. Otherwise `proposed canonical: <shape> (k/n) — ratify?` only at 30 sites or more and a share of 0.75 or more, counted on the newest files when history allows; else `undetermined, ask`. A person picks the winner through `/setup-project --refine`; never you.

### 3. Declared but unenforced (AL-03): LOW, MEDIUM when an ADR declares it
Ask it of every T2 rule and every T1-warn and T1-noci rule. Could a tool this stack runs express it (naming, imports, layers, tokens, copy)? If only a reader can judge it, it is `agent-checked`, not a fault. Does CI lint that folder? Read the CI step's own path. Does a structural test in CI already assert it? Then it is enforced. Cite the rule's line and the CI line. Proof V390: the count with the rule at `error`, from a scratch config or `--rule`, never by editing the project's. Fix: turn it on with a shrink-only baseline, or have the doc mark it `agent-checked`.

### 4. The doc is stale (AL-04): advisory, a doc update
Do 80% or more of the rule's sites do the other thing, and 90% or more of the files added in the last six months? Do the newest files follow the **doc**? Then code is moving toward it: AL-32, not this. Also compare each literal a doc states (a path prefix, a header, a folder) with the code. Print `doc stale: <path:line>`, both counts and the newest five files. No history: `AL-04 candidate (history-blind)`. The code is not rewritten.

## Large results

Only T1 and T2 rows can become findings, so drop the rest first. Group rows by rule and wrong shape, rank newest files first, and read 30 groups fully: the rule, two sites that follow it, two that break it. The rest is `Live, unreviewed (k groups / n hits)`, or `Live, ratcheted (…)` once the rule is on with a baseline. Never `checked`.

## Owners

Wrappers, helpers and imports: `wrapper-adoption-scan`. Names and places: `naming-layout-scan`. Suppressions, baselines, a package left out of CI while its siblings are in (AL-31), half-done migrations: `convention-ratchet-scan`. A row from another pack's detector still passes §1 here.

## Output

The tier line, the AL-01 count, the rules to confirm first, then one line per finding, standing alone and opening with its full path:

```
ai/conventions.md:52  §3 AL-03 LOW  "Forms bind through `useAppForm`" (T2): no lint rule says it. V390: no-restricted-imports at error over apps/web/src gives 9. Fix: turn it on with a baseline.
```

Then every class: `§0 built (static)`, and §1 to §4 each `checked (k → m)`, `N/A (reason)`, `blocked (reason)` or `Live, …`.

## Stops

- Never a row without its oracle line and quote (or rule id and config file), tier and count.
- Never a ledger row from §2 or §4. Never a T2g line enforced as written.
- Never edit the project's config, docs or CI. Nothing is downloaded: a missing tool is `blocked`.
- Refute with `../../../../snippets/refute-before-report.md` § 10 and `../../../../snippets/precedents/align.md`; oracles in `../../../../snippets/proof-oracles.md` § Align. Run alone: do it as a second pass and tag rows `self-verified`; list what falls as Unconfirmed, Hardening, Pre-existing or Refuted.
