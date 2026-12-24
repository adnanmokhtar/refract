---
name: duplication-scan
description: "Use when asked about copied code, or when a bug was fixed but still happens from another screen, worker or service: copies where a fix reached one side, one business rule written twice, clones a change adds. Proved by an input where the two copies disagree."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: duplication-scan

The harm is not the copy. It is the fix that reached one copy and not the other: rounding corrected in the API and not in the worker, a limit added to the form and not to the import. A clone count, a size or a percentage says where to read and is never a finding.

## Run it

`BASE=<merge-base, for a diff> bash <this folder>/scripts/duplication-scan.sh <root>`, from the repository root. It uses the project's `jscpd` when installed and never downloads it; otherwise `scripts/clones.py` finds exact copies and copies with a gap of up to 3 lines, not renamed ones. `scripts/divergence.py` reads git for pairs where one side took a fix the other did not; `scripts/new-clones.py` counts what a diff added. How to read the groups:

- **1** pairs: `DIVERGENT?` a fix on one side; `WIDE?` that fix touched over 30 files, read it anyway; `history-blind k/n` above half means git cannot tell: read every near-miss pair side by side, and call §1 `partial`.
- **2** one rule name defined in two areas. **2b** one rule file name in two areas.
- **3** clones the change added. `neither` equal to the total means the base scan was empty: `blocked`. No base: `N/A`.

`NOT-RUN` and `FAILED` mean nobody looked. About 60 files or fewer, or no shell: list every function that decides money, tax, limits, status, permission or validation, with its file. Any name or meaning that appears twice is a pair. Read both line by line.

What it cannot see: the same rule under two names (read the glossary); a fix that rewrote more than 3 lines, or whose commit does not say "fix" (`git log -S '<the fixed text>' -- <both paths>`).

Clone tools per stack and jscpd's traps: `references/clone-tools.md`, opened only to run one.

## When it is a finding

All four: both copies are **one rule**, same inputs, purpose and spec, that must change together; they disagree on an input (names, logs and messages do not count); a real entry point reaches the wrong copy; and it is wrong by something written: the fix's test, a spec, a documented rule. "They differ" alone is a question.

## The classes

### 1. Copies that drifted
Put them side by side: which lines differ, and does each change an output? Read the fix commit: what input was it for? Did the other side take the same fix in another form (a guard, a shared helper)? MEDIUM; HIGH on money, permission, tenant or write paths.

```
BAD:   api/pricing.ts rounds half-even since "fix: totals off by a cent"
       worker/totals.ts, the same block, still Math.round
GOOD:  both call one rounding function
```

### 2. One rule written twice
Server and client, API and worker, two services, two languages. Walk both with the same inputs: zero, negative, the boundary, the last day, a rounding tie, each status, a missing value. Compare order of rounding, inclusive or exclusive bounds, day counts, defaults, and which cases each refuses. The first input with two answers is the finding. Which copy is right: the spec, the docs, or the one the saved data goes through. Report it at the wrong copy and name the other. MEDIUM when a live path meets the difference; HIGH on money. Copies that agree: Hardening, they will drift.

### 3. Clones a change added
On a diff, with an end in a changed file, and one rule that will need the same next change. LOW; MEDIUM past 3 copies. Already there at the base: Pre-existing. On a whole repo: one Hardening line with the count.

## What makes it safe

- Two blocks that look alike and are different rules, or evolve apart on purpose. A shared helper with a flag for each case is often worse than the copy.
- Client and server checks made from one schema, or held together by a test that compares them.
- Generated code, tests, migrations, tables of data; a copy kept for measured speed, with the measurement.
- A copy nothing runs: `dead-code-scan` §1, delete it. A list of exports only tests use, if the project keeps one, answers this fast.

Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 46, § 51, § 53 to § 55, § 58, § 61, § 63, § 90, § 91.

## Prove it

Feed both copies the same input, or generated inputs with a fixed seed; the first disagreement is the witness. For §1, point the fix's own test at the other copy: it fails. For §3, the new-clones run exits 1 before and 0 after, with no ignore entry added and no limit raised ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V85, V86). No shell: work the input by hand through both and write both results; if either depends on something unread, **Unconfirmed**.

§1 and §2 change behaviour: `/quality-fix`, test first, then one implementation or the fix in each. §3 does not: `/simplify` or `/refactor`. On a bug fix, look for siblings the same way: every copy found is fixed, explained or listed ([`fix-bug-core.md`](../../../../snippets/fix-bug-core.md)).

Many hits: exact pairs on a whole repo are never read one by one. Near-miss pairs and rule names first, money, permission, tenant and quota before the rest. The remainder is `Live, unreviewed (k groups / n pairs)` with the command that continues.

## Not this skill

Every table, form or header behind one component: `/unify-surfaces`. A copy of a wrapper the project already names: `/align`. A slip inside one function (`a.x == b.x && a.y == b.x`): `correctness-smell-scan`. A contract that drifted between services: `api-snapshot`, `contract-test`; not installed, report it here as §2, tagged `contract-class (owner pack not installed)`.

## Output

```
worker/totals.ts:12-30 and api/pricing.ts:40-58  HIGH  §1 the half-even fix (a1b2c3d) never reached the worker
  10.125 gives 10.13 from the worker, 10.12 from the API (test fails) · fix: the worker calls roundMinor()
Verification: 23 candidates, 1 finding, 1 unconfirmed, 1 hardening, 20 refuted
Class coverage: §1 checked (77 pairs, 10 one-sided fixes, 1 finding) · §2 checked (13 names) · §3 N/A (no base)
```

Every finding names both copies, the lines that differ, the input that decides, who reaches the wrong copy, the proof and the fix. A hit is not a finding. A HIGH row stands only after a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); run alone, do that pass yourself and mark it `self-verified`. All three classes on every run; never "no duplication" without that line, or from a scan that read no files.
