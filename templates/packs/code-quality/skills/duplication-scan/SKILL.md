---
name: duplication-scan
description: "Finds copied code that has come apart, as when a bug was fixed but still happens from another screen, worker or service: a fix that reached one copy, one business rule written twice, clones a change adds. Proved by an input where the copies disagree."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: duplication-scan

The harm is not the copy. It is the fix that reached one copy and not the other: rounding corrected in the API and not in the worker, a limit added to the form and not to the import. A clone count or a percentage is never a finding.

About 60 files or fewer, or no shell: list every function that decides money, tax, limits, status, permission or validation. Any name or meaning that appears twice is a pair; read both line by line. Larger, from the repository root: `BASE=<merge-base, for a diff> bash <this skill's base directory>/scripts/duplication-scan.sh <root>`. It uses the project's `jscpd` when installed, never downloads it, else `scripts/clones.py` (exact copies and gaps of up to 3 lines, not renamed ones). Its groups:

- **1** pairs (`scripts/divergence.py`, from git): `DIVERGENT?` a fix on one side; `WIDE?` that fix touched over 30 files, read it anyway; `history-blind k/n` above half means git cannot tell: read every near-miss pair side by side, and call §1 `partial`.
- **2** one rule name defined in two areas. **2b** one rule file name in two areas.
- **3** clones the change added (`scripts/new-clones.py`). `neither` equal to the total means the base scan was empty: `blocked`. No base: `N/A`.

`NOT-RUN` and `FAILED` were not searched. What it cannot see: one rule under two names (read the glossary); a fix that rewrote more than 3 lines, or whose commit does not say "fix" (`git log -S '<the fixed text>' -- <both paths>`). Other clone tools and jscpd's traps: `references/clone-tools.md`, to run one.

**A finding needs all four:** both copies are **one rule** that must change together; they disagree on an input; a real entry point reaches the wrong copy; and it is wrong by something written (the fix's test, a spec, a documented rule). "They differ" alone is a question.

## Classes (the number is the §)

1. **Copies that drifted.** Which lines differ, and does each change an output? Read the fix commit: what input was it for? Did the other side take the same fix in another form? MEDIUM; HIGH on money, permission, tenant or write paths.
2. **One rule written twice:** server and client, API and worker, two languages. Walk both with zero, negative, the boundary, the last day, a rounding tie, each status, a missing value; compare order of rounding, inclusive or exclusive bounds, defaults, and which cases each refuses. The right copy is the spec's, or the one the saved data goes through; report at the wrong one and name the other. MEDIUM when a live path meets the difference; HIGH on money. Copies that agree: Hardening.
3. **Clones a change added:** on a diff, one rule that will need the same next change. LOW; MEDIUM past 3 copies. Already there at the base: Pre-existing. On a whole repo: one Hardening line with the count.

**Safe:** alike blocks that are different rules or evolve apart on purpose (a shared helper with a flag for each case is often worse); checks made from one schema, or held together by a test that compares them; generated code, tests, migrations, data tables. A copy nothing runs is `dead-code-scan` §1. More: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 46, § 51, § 53 to § 55, § 58, § 61, § 63, § 90, § 91.

## Prove it

Feed both copies the same input, or generated inputs with a fixed seed; the first disagreement is the witness. For §1, point the fix's own test at the other copy: it fails. For §3, the new-clones run exits 1 before and 0 after, with no ignore entry added ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V85, V86). No shell: work the input by hand through both; if either depends on something unread, **Unconfirmed**.

§1 and §2 change behaviour: `/quality-fix`, test first. §3 does not: `/simplify` or `/refactor`. One look for every table or form: `/unify-surfaces`; a copy of a wrapper the project already names: `/align`. A contract that drifted between services: `api-snapshot`, `contract-test`; not installed, report it here as §2, tagged `contract-class (owner pack not installed)`.

Exact pairs on a whole repo are never read one by one: near-miss pairs and rule names first, money, permission, tenant and quota before the rest. The remainder is `Live, unreviewed (k groups / n pairs)`.

## Output

```
worker/totals.ts:12-30 and api/pricing.ts:40-58  HIGH  §1 the half-even fix (a1b2c3d) never reached the worker
  10.125 gives 10.13 from the worker, 10.12 from the API (test fails) · fix: the worker calls roundMinor()
Verification: 23 candidates, 1 finding, 1 unconfirmed, 1 hardening, 20 refuted
Class coverage: §1 checked (77 pairs, 10 one-sided fixes, 1 finding) · §2 checked (13 names) · §3 N/A (no base)
```

All three classes, every run. A HIGH row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it last and mark it `self-verified`.
