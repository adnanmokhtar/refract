---
name: align-detect
description: "Align's class ledger: the 34 AL classes, who finds and who closes each, the older class names, and how to run the four align detectors and the installed owner detectors. Opened by the align commands; not an audit by itself."
kind: skill
pack: align
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: align-detect

The table every align command reads. It searches nothing itself.

## The class ledger

| AL | Class | Detector | Owner | Closer |
|---|---|---|---|---|
| 01 | Invented convention | `convention-oracle` §1, on every row | align | drop and count |
| 02 | Split, no declared winner | `convention-oracle` §2 | align | a person ratifies → `/setup-project --refine` |
| 03 | Declared, unenforced | `convention-oracle` §3 | align | turn the rule on with a ratchet (V395) |
| 04 | Doc contradicts the code | `convention-oracle` §4 | align | doc update by a person |
| 05 | Literal equals a token | `design-token-audit` §1, §3, §10 | ui-ux | align, EQ `replace-with-shared` |
| 06 | Only a nearest token | `design-token-audit` swap trap | ui-ux | VC with approval (V407), or `/polish` |
| 07 | Arbitrary or default palette | `design-token-audit` §2, §8 | ui-ux | align if EQ, else `/polish` |
| 08 | Primitive tier where semantic is required | `design-token-audit` §8 | ui-ux | align when one semantic candidate exists |
| 09 | Deprecated token or component | `design-token-audit` §7 | ui-ux | align if EQ; `/upgrade-dep` for a bump |
| 10 | Style pushed over a design-system component | `design-token-audit` §3, §5 | ui-ux | report only |
| 11 | Raw primitive where a wrapper exists | `wrapper-adoption-scan` §1 | align | align `replace-with-shared` |
| 12 | Native element where a component exists | `design-token-audit` §6 | ui-ux | align if EQ, or `/unify-surfaces` |
| 13 | Copy of a named helper | `wrapper-adoption-scan` §2 | align | `dedupe` after V403; copies differ → `/quality-fix` |
| 14 | Deep import past an entry | `wrapper-adoption-scan` §3 | align | align |
| 15 | Required prop or gate missing | `wrapper-adoption-scan` §4 | align | align `add-gate` |
| 16 | File or folder name | `naming-layout-scan` §1 | align | align `rename` (git mv) |
| 17 | Identifier | `naming-layout-scan` §2 | align | align `rename` (language server) |
| 18 | Synonym against the glossary | `naming-layout-scan` §3 | align | align `rename`, internal names only |
| 19 | Placement | `naming-layout-scan` §4 | align | align (move) |
| 20 | Layer direction | `architectural-diagnosis` §1 | code-quality | align through a named public entry; rework → `/optimize` |
| 21 | Private cross-module import | `architectural-diagnosis` §1–§2 | code-quality | as AL-20 |
| 22 | Banned or unlisted library | `wrapper-adoption-scan` §5 | align | align |
| 23 | Envelope against a declared contract | `edge-error-scan` §6–§7 | backend | `/backend-fix`; none declared → `/polish` |
| 24 | Field or path casing | `api-consistency-audit` §3, §3b | backend | `/polish` |
| 25 | Pagination style | `api-consistency-audit` §4 | backend | `/polish` |
| 26 | Hard-coded copy | `i18n-scan` §1 | frontend | align only when an equal key exists; else `/frontend-fix` |
| 27 | Key namespace, missing keys | `i18n-scan` §2 | frontend | `/frontend-fix` |
| 28 | Dropped a11y convention | `a11y-code-scan` | frontend | align in the AL-15 form; else `/frontend-fix` |
| 29 | Convention rule silenced | `convention-ratchet-scan` §1 | align | align `remove` and fix, or a real reason |
| 30 | Ratchet regression | `convention-ratchet-scan` §2 | align | revert the growth |
| 31 | Per-package config drift | `convention-ratchet-scan` §3 | align | config edit (heavy tier) |
| 32 | Half-finished declared move | `convention-ratchet-scan` §4 | align | align, ratcheted |
| 33 | One pattern fixed two ways | `align-sweep-gate.py consistency` | align | blocks the fix run |
| 34 | Edit outside the row's scope | `align-sweep-gate.py scope`, `lock-paths` | align | blocks the row |

An owner pack that is installed grades its own class: its rows arrive as `routed (<closer>)`, and align closes only those the table gives it, when the owner marked them EQ with a T1 or T2 oracle. Not installed: `N/A (owner pack <x> not installed)`, or `routed (<x>: k seen)` when a reader saw sites. Code-quality and security are always installed.

## The legacy class map

A new row carries `al_class:` and, for older readers, the old `class:` too.

| Old `class` or `subclass` | Now |
|---|---|
| `reinvented-wrapper`, `raw-library-component` | AL-11; a native element is AL-12 |
| `drift` | the AL id of the rule it cites (14, 16 to 19, 22); unmapped is read as AL-16 |
| `stack-specific`, `design-token-drift` | AL-05; AL-06 when the swap is not equal |
| `i18n-key-drift` | AL-26; catalog defects AL-27 |
| `permission-gate-drop`, `default-true-prop` | AL-15 |
| `a11y-violation` | AL-28 |
| `duplicated-logic` | AL-13 when the original is a named helper; else code-quality |
| `missing-ui-state`, `motion-drift`, `responsive-drift`, `lifecycle-hook-wrong` | ui-ux or frontend; AL-11 when a declared wrapper is bypassed |
| `silent-catch`, `unhandled-io`, `dead-code`, `over-abstraction`, `solid-violation`, `clean-code` | code-quality → `/quality-fix`, `/refactor`, `/optimize` |
| `performance` · `security` | `/perf-fix`, `/db-fix` · `/security-fix` |
| `duplicated-surface-styles` | never a class: AL-11, AL-12 or `/unify-surfaces` |

## Dispatch

**Inputs.** `../convention-oracle/scripts/align-scan-context.sh <root>` builds the oracle map and prints the detectors present. Wrappers and helpers are named in the first of `.claude/_extracted-idioms.md`, `.claude/codebase-profile.md` (T2g), `ai/conventions.md`.

**Whole repo:** all four align detectors, then each installed owner detector in the table, up to `--max-subagents` (5) at once, sharing one `$RUN`.

**A diff:** by what it touches; the rest is `N/A (no signal in the diff)`.

| Touched | Run |
|---|---|
| an import, an `exports` map | `wrapper-adoption-scan` §1, §3, §5; `convention-ratchet-scan` §1 |
| a wrapper element, a helper definition | `wrapper-adoption-scan` §2, §4 |
| a new or moved file, a new identifier | `naming-layout-scan` |
| a lint config, a baseline, a disable | `convention-ratchet-scan` §1–§3; `convention-oracle` §3 |
| `ai/conventions.md`, an ADR, the glossary, `ai/modules.md` | `convention-oracle` §2–§4 |
| a style, copy, a handler or DTO | the owner's detector, when installed |

**Merging.** One row per site; the owner's class wins. T2g rows collapse to one line per rule.

## Missing things reduce, they never halt

| Missing | Line |
|---|---|
| any doc and any T1 rule | `AL-nn N/A (no declared convention)` |
| a tool | `blocked (<tool> not installed)`, then its search |
| a search that exits 2 | `AL-nn blocked (rg exit 2: <group>)` |
| a rule that matched 0 files | `AL-nn NOT RUN (rule matched 0 files: <rule>)` |
| history | `history-blind (<reason>)` on AL-02, AL-04, AL-30, AL-32 |

## Output

One ledger row per site (`ai/patterns/align-ledger.md` § Record format), all 34 classes with a status, then `RAN k of 4 align detectors · OWNERS RAN k of n`. A row with no live `file:line`, or an `oracle:` that does not resolve (`convention-oracle` §1), is dropped and counted.

## Notes

Not named `detect-drift`: the learning pack ships that command, and a skill hides a command of the same name.
