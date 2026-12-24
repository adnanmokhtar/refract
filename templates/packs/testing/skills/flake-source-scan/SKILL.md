---
name: flake-source-scan
description: Use when tests fail now and then, or to check a suite for flakiness before a release. Finds the sources. Real clock, zone and expiring fixture dates, unseeded random values, fixed sleeps, real network, state shared between tests, leaked timers and handles, fixed ports, brittle browser waits.
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: flake-source-scan

The fault: the result depends on something the test does not control: the clock, a random draw, the machine's speed, the network, or what
ran before it. This skill reads the whole suite for sources; `/flaky-test-hunt` runs one flaky test down.

## Run

1. **Small target (about 60 files or fewer): read every test, helper and runner config whole and put each class below to it.** Larger: run
   `bash <this skill's base directory>/scripts/flake-source-scan.sh <root>` (installed as `.claude/skills/flake-source-scan/scripts/`). Group **N**
   feeds class **§ N**; group 0 is context (what is already frozen, reset or blocked); `NOT-RUN` was not searched. No Bash: Grep for the
   words each class names, and mark it `checked (manual)`.
2. Open the stack file of each runner: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md),
   [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md), [`rust`](references/rust.md). It
   holds how to freeze, seed, shuffle, cut the network and repeat.
3. For each hit follow the value to an assertion or a branch. It reaches none: not a finding.

What the script cannot see: a file that freezes the clock in one `describe` and reads it raw in another; a clock read inside the service
under test (`new Date()`, `NOW()`); a sleep in a helper with another name; rows with no `ORDER BY` checked by index. Read
date-heavy and money tests by hand.

**A finding** reaches an assertion or a branch, differs in CI or will, is pinned by nothing in the test or the config, and a run can show it.
A cause CI can never meet is hardening.

## Classes

High when it is on a money, auth, tenant or write test, or CI already shows it red and green on one commit.

### 1. Clock, zone, calendar
Medium; high when a fixture date expires within 90 days. "Today" cut from an ISO string is the UTC day; a date parsed in UTC and read with
`getDate()` moves with the zone; a fixed `expiresAt: '2026-12-31'` turns red the day after. Ask: does the code compare it with the real clock?
Is `TZ` or the clock pinned in setup? Safe: a wire-mapping test that never reads the clock; a date built from local parts. Fix: freeze the
clock, or derive the date from it. When the shipped code has the bug, it goes to `/fix-bug`.

### 2. Random values
Low; medium when the shape can fail a validator. `Math.floor(Math.random() * 1e8)` in a phone number is sometimes short; a faker name with an
apostrophe. Safe: an opaque id nobody asserts and nothing validates. Fix: a seed printed on failure, or a counter.

### 3. Fixed sleeps and time limits
Medium. A sleep that waits for something the test could await; `expect(elapsed).toBeLessThan(100)`. Safe: under fake timers; the wait is
the behaviour (a TTL) with slack. Fix: wait for the row, event or response with a deadline.

### 4. Real network
Medium. A unit or integration test that calls a real host, an SDK's default endpoint or telemetry included. Safe: loopback, a container, a
reserved domain, a tagged end-to-end suite. Fix: block the network in setup, then stub the call.

### 5. State shared between tests
Medium. A module-level array or map never emptied; `process.env` written and not restored; a spy never restored (`clearMocks` clears calls,
not the fake); a session fixture that tests change. Safe: only read; reset in a hook or by config; a declared order. Jest gives each
file its own modules and environment, so the leak stays inside the file.

### 6. Async leaks
Medium. `--forceExit` over open handles; fake timers never put back; a user action or query with no `await`; an interval never cleared.
Fix: close what the suite opens, then drop the flag. Whether the flag hides a red test: `suite-execution-scan` § 4.

### 7. Parallel runs and platforms
Medium. A fixed port or shared temp path; one database for several workers; `t.Parallel` beside `os.Setenv`; the order of a set or hash asserted (JS
maps and Python dicts keep order: safe); a locale or path separator. Fix: port 0, a temp folder, a database per worker, sort first.

### 8. Browser tests
Low; medium when the suite is retried because of it. `waitForTimeout`, `networkidle`, `click({ force: true })`, `expect(await x.isVisible())` read once, CSS-chain or
XPath selectors. Fix: `await expect(locator)…`, a role, label or test id. Safe: `force` on a native control the app hides, with a reason.

**`order` line:** say whether any config shuffles the tests. None: `NOT TESTED`, never "clean", and not a finding by itself.

## Proof

Change the one thing and run once: red before the fix, green after. Record the seed, `TZ`, date, worker count or order used.
§ 1: `TZ=Pacific/Kiritimati`, `TZ=America/St_Johns`, a date past the fixture's. § 2: three seeds, or the bad value by hand. § 3: a loaded machine,
twice the workers. § 4: the network off. § 5: three shuffles, then the test alone, then the pair. § 6: the runner's open-handle report.
§ 7: full workers, two runs with no cleanup. § 8: repeat with retries off.

Only a timing race needs repeats: say `k of N`, or `p < 3/N`; never "stable". Commands:
[`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V67 to V69 and V73. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md).
A retry, a longer sleep, a raised timeout or a skip is never the fix.

## Not here

Retries → `suite-execution-scan` § 6. An assertion nobody awaits → `assertion-strength-scan` § 3. Invalid fixtures → `test-factories`. A real race the test
exposes → `/fix-bug`, with the test as its proof.

## Output

```
flake-source-scan: jest 30, playwright; context: no shuffle, clearMocks only, no network guard
1. test/stock-ledger.spec.ts:512                                      [report-with-fix]  high
   § 1 expiryDate '2026-12-31'; inventory.service.ts:88 compares it with now. Date set to 2027-01-01: 3 red.
   Fix: addDays(clock.now(), 90).
Verification: 14 candidates, 1 finding, 1 unconfirmed, 12 cleared
Class coverage: order NOT TESTED · § 1 checked (6 → 1) · § 2 checked · … · § 8 N/A (no browser tests)
```

`[report-with-fix]`: traced to an assertion and flipped, or certain by date. `[report-flagged]`: one link unproven, named with its command. The order
line and all eight classes are printed: `checked`, `checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed (n)`. A high row is confirmed by a
second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass yourself and tag it `self-verified`.
