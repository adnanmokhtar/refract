---
name: correctness-smell-scan
description: "Finds logic bugs that show for one input: off by a day, off by a cent, wrong order, always-true conditions, dropped results, shared state, unhandled statuses, time zones, breakpoints left in. Not for two requests racing (logic-race-scan)."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: correctness-smell-scan

Code that is right for most inputs and wrong for one. That input is the proof.

About 60 files or fewer: read every file and put each class to it. Larger: `bash <this skill's base directory>/scripts/correctness-smell-scan.sh <root>`. Group **N** feeds **§N**; group 0 is versions, zones, libraries and rules already on. `NOT-RUN` and `FAILED` were not searched: the class is `partial` or `blocked`, never clean. Search cannot see types (`xs.sort()` is wrong on numbers, right on ISO dates) or money in a variable called `v`: follow the value, not its name.

The stack's own rules, installed tools only (absent `NOT-RUN`, errors `blocked`): `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md` (NestJS: ts; Django: python). A rule at error in CI owns its hits.

**A finding needs all four:** you can name the input and the wrong output; the right output is written somewhere (a spec, a doc, a test name, a type, a sibling that does it right), not your opinion; a real entry point can carry that input past every check above it; nothing under "Safe" applies.

## Classes (the number is the §)

1. **A result computed and dropped:** `title.trim();`, `amount.setScale(…);`. Also two same-typed arguments in the wrong order. HIGH when the value is written or sent; else MEDIUM.
2. **Equality, conditions and patterns.** Write the truth table: `x != a || x != b` is always true. `==` compares references on strings, boxed numbers and date objects, and breaks across zones on two times. **Does the write after a guard store what the guard tested** (`+=`, not `=`)? A pattern: `^a|b$` passes `aX`; a `/g` pattern reused with `test()` alternates. HIGH on money, guards, cache keys and duplicates; else MEDIUM.
3. **Shared or captured state:** a mutable default, `sort()` on the caller's object, an effect that reads a value it does not list, a body read twice, a Go `err` hidden by `:=`, a module-level value changed per request. HIGH when it crosses requests or saves a stale value; else MEDIUM.
4. **Numbers, bounds and order.** BLOCKER on money, tax and ledgers; HIGH on quantities, durations and exports; else MEDIUM.
   - Money: floats (`Math.round(1.005 * 100)` is 100), where rounding happens and which way, how many decimals the currency has (0, 2 or 3). A policy nobody wrote down is a question.
   - What `""`, `"12abc"`, `"1e3"` parse to; whether the first page is 0 or 1; the last partial chunk; `reduce` or `max` on an empty list; seconds given to a milliseconds timer; numbers sorted as text; a comparator that returns true or false.
5. **Statuses and moves.** List the members of the type: which one falls into `default` and is answered as if known? A status written with no check of the current one; a final state that can be left. BLOCKER on order, payment and subscription life cycles; MEDIUM on display.
6. **Time, zone, locale and text.** BLOCKER on billing periods, schedules, expiry and legal deadlines; MEDIUM on display.
   - A date with no time (`'2026-03-29'`) parses as UTC midnight; local getters read the 28th anywhere west of UTC. Parse and read in one zone, or keep dates as dates.
   - Is a day a length (a timeout: fine) or a calendar step (billing: a clock change makes it 23 or 25 hours)? A month as 30 days, 31 January plus a month, 29 February.
   - Whose zone owns the rule? `YYYY` is the week year in Java patterns. Case changes of codes under a Turkish locale. Text cut inside an emoji.
7. **A breakpoint left in:** `breakpoint()`, `binding.pry`, `dd()`, `dbg!` stops or ends a request: HIGH. A JavaScript `debugger` does nothing without an inspector: LOW.

**Safe:** a `default` over a set others own, or one that throws; changing an array this function made; Go 1.22+ loop variables; whole minor units divided by 100 only to show them; a typed amount converted by its printed digits; a cutoff `now - days * DAY`. More: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 33 to § 46, § 84, § 85, § 92.

## Prove it

Run the real entry point and compare with the sourced answer ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V83): every row of the truth table; `1.005`, `2.5`, `-2.5`; sizes 0, 1, k-1, k, k+1; every enum member; the suite under `TZ=Pacific/Kiritimati` and `TZ=Etc/GMT+12`; 29 February, the 31st, both clock changes. No harness: **Unconfirmed**, with that test written out. Never fix by special-casing the input or a tolerance on money. A rounding mode, a business zone or a stored format is a person's decision.

Many hits: group by callee, money, saved data and outside contracts first; the rest is `Live, unreviewed (k groups / n hits)`.

Races on a balance or stock go to `logic-race-scan`, screen requests landing out of order to `client-data-scan`, ReDoS and host lists to `injection-scan` and `ssrf-scan`. Owner not installed: report it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
src/billing/rows.ts:58  BLOCKER  §4 float money  Math.round(unitPrice * 100)
  input 1.005 gives 100, docs/billing.md says 101 (test fails) · fix: toMinorUnits(decimal, currency)
Verification: 41 candidates, 2 findings, 1 unconfirmed, 31 hardening, 7 refuted
Class coverage: §1 checked (2 hits, 0) · §2 partial (no type-aware rule) · … all seven
```

A HIGH or BLOCKER row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it last and mark it `self-verified`.
