---
name: correctness-smell-scan
description: "Use when asked to find logic bugs, or for off by a day, off by a cent, wrong order, wrong for some users: dropped results, always-true conditions, shared state, float money, unhandled statuses, time zones, breakpoints left in. Each proved by one input."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: correctness-smell-scan

Code that is right for most inputs and wrong for one. That input is the proof.

## Run it

`bash <this folder>/scripts/correctness-smell-scan.sh <root>` prints groups of `file:line`; group **N** feeds class **§N**, group 0 is context (versions, zones, libraries, rules already on). `NOT-RUN` and `FAILED` mean nobody looked: `partial` or `blocked`, never clean.

About 60 files or fewer: read every file and put each class's question to it. No shell: search `round`, `parseFloat`, `toFixed`, `float(`, `new Date(`, `getDate`, `now(`, `days`, `86400`, `switch`, `default:`, `match`, `||`, `!=`, `.sort(`, `.replace(`, `.trim(`, `=[]`, `Effect(`, `slice(`, `setTimeout`, `debugger`, `breakpoint`.

Search cannot see types (`xs.sort()` is wrong on numbers, right on ISO dates) or money in a variable called `v`. Read around every hit and follow the value, not its name.

Tool rules and commands: open only the file of a stack you found (NestJS: ts; Django: python). `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md`. A rule at error in CI owns its hits.

## When it is a finding

All four: you can name the input (value, order, zone, locale) and the wrong output; the right output is written somewhere (a spec, a doc, a test name, a type, a sibling that does it right), not your opinion; a real entry point can carry that input past every check above it; nothing below makes it safe.

## The classes

### 1. A result computed and dropped
`title.trim();`, `date.plus(…);`, `amount.setScale(…);` on a value that never changes in place. Does the code below use the old one? Same class: two same-typed arguments in the wrong order (`transfer(to, from)`). HIGH when the value is written or sent; else MEDIUM.

### 2. Equality, conditions and patterns
Write the condition's truth table. `x != a || x != b` is always true, `x == 'a' or 'b'` too; `if (x = y)` assigns. `==` on strings, boxed numbers or date objects compares references; on two times it breaks across zones; decimals of different scale; NaN. Does the write after a guard store what the guard tested (`+=`, not `=`)? A pattern: whole value or any part? `^a|b$` passes `aX`; a `/g` pattern reused with `test()` alternates. HIGH on money, guards, cache keys and duplicates; else MEDIUM.

### 3. Shared or captured state
A mutable default; `sort()` or a write on the caller's object; a closure that sees the last loop value; an effect that reads a value it does not list; a body read twice; a Go `err` hidden by `:=`; a module-level value changed per request. HIGH when it crosses requests or saves a stale value; else MEDIUM.

### 4. Numbers, bounds and order
- **Money:** floats (`Math.round(1.005 * 100)` is 100), where rounding happens and which way, how many decimals the currency has (0, 2 or 3). A policy nobody wrote down is a question.
- **Parsing:** what do `""`, `"12abc"`, `"1e3"` and `"08"` become? Does the largest real value fit?
- **Bounds:** first page 0 or 1; `<=` on a length; the last partial chunk; `reduce` or `max` on an empty list.
- **Units and order:** seconds given to a milliseconds timer; numbers sorted as text; a comparator that returns true or false.

BLOCKER on money, tax and ledgers; HIGH on quantities, durations and exports; else MEDIUM.

### 5. Statuses and moves
List the members of the status type. Which one falls into `default`, and is it answered as if known? A missing `break`. A status written with no check of the current one; a final state that can be left. BLOCKER on order, payment and subscription life cycles; MEDIUM on display.

### 6. Time, zone, locale and text
- A date with no time (`'2026-03-29'`) parses as UTC midnight. Read back with local getters (`getDate`, `getMonth`) it is the 28th anywhere west of UTC: parse and read in one zone, or keep dates as dates.
- Is a day a length (a timeout: fine) or a calendar step (billing: a clock change makes it 23 or 25 hours)? A month as 30 days, 31 January plus a month, 29 February.
- Whose zone owns the rule? `YYYY` is the week year in Java patterns.
- Case changes of codes under a Turkish locale; text cut inside an emoji.

BLOCKER on billing periods, schedules, expiry and legal deadlines; MEDIUM on display.

### 7. A breakpoint left in
`breakpoint()`, `pdb`, `binding.pry`, `dd()`, `dbg!` in shipped code stops or ends a request: HIGH. A JavaScript `debugger` does nothing without an inspector: LOW.

## What makes it safe

- `x == null` in JavaScript; identity where identity is meant (enums, `is None`); small whole-number floats.
- A `default` over a set others own (HTTP codes, a vendor's types), or one that throws.
- Changing an array this function made; Go 1.22+ loop variables; hash arithmetic that wraps.
- Whole minor units divided by 100 only to show them. A typed amount converted by its printed digits.
- A cutoff `now - days * DAY`; screen text in the user's locale.

Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 33 to § 46, § 84, § 85, § 92.

## Prove it

Run the real entry point with the input and compare with the sourced answer; it fails before the fix, and a normal input passes ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V83). Inputs: every row of the truth table; `1.005`, `2.5`, `-2.5`; sizes 0, 1, k-1, k, k+1; every enum member; the suite under `TZ=Pacific/Kiritimati` and `TZ=Etc/GMT+12`; 29 February, the 31st, both clock changes. No harness: **Unconfirmed**, with that test written out. Never fix by special-casing the input or a tolerance on money. A rounding mode, a business zone or a stored format is a person's decision.

Many hits: group by callee; read money, saved data and outside contracts first; the rest is `Live, unreviewed (k groups / n hits)` with the command that continues.

## Not this skill

Two requests racing on a balance, stock or quota: `logic-race-scan`, `transaction-scan`. Screen requests that land out of order: `client-data-scan`. Column types: `schema-integrity-scan`. ReDoS and host lists: `injection-scan`, `ssrf-scan`. Sort and random contracts: `algorithm-contract-scan`. Owner not installed: report it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
src/billing/rows.ts:58  BLOCKER  §4 float money  Math.round(unitPrice * 100)
  input 1.005 gives 100, docs/billing.md says 101 (test fails) · fix: toMinorUnits(decimal, currency)
Verification: 41 candidates, 2 findings, 1 unconfirmed, 31 hardening, 7 refuted
Class coverage: §1 checked (2 hits, 0) · §2 partial (no type-aware rule) · … all seven, every run
```

Every finding names the line, the input, the wrong and right output with its source, who reaches it, proof and fix. A hit is not a finding. A HIGH or BLOCKER row stands only after a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); run alone, do that pass yourself and mark it `self-verified`. Never "no logic bugs" without the coverage line.
