---
name: flake-source-scan
description: "Reads a test suite for sources of flakiness: real clock, zone, expiring fixture dates, unseeded random, fixed sleeps, real network, shared state, leaked timers, fixed ports, brittle browser waits. To run one flaky test down: /flaky-test-hunt."
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: flake-source-scan

The result depends on something the test does not control.

**Small target (about 60 files or fewer): read every test, helper and runner config whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/flake-source-scan.sh <root>`; group **N** feeds **§ N**, group 0 is what is already frozen, reset or blocked, `NOT-RUN` was not searched. No Bash: search by hand, `checked (manual)`. How to freeze, seed, shuffle, cut the network and repeat, per runner: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md), [`rust`](references/rust.md).

The script cannot see a clock frozen in one `describe` and read raw in another, a clock read inside the service under test (`new Date()`, `NOW()`), a sleep in a helper with another name, rows with no `ORDER BY` checked by index. Read date-heavy and money tests by hand.

**A finding** reaches an assertion or a branch, differs in CI or will, is pinned by nothing in the test or the config, and a run can show it. A cause CI can never meet is hardening.

## Classes (the number is the §)

High on a money, auth, tenant or write test, or when CI already shows it red and green on one commit. Else medium, or as said.

1. **Clock, zone, calendar** (high when a fixture date expires within 90 days). "Today" cut from an ISO string is the UTC day; a date parsed in UTC and read with `getDate()` moves with the zone; a fixed `expiresAt` turns red the day after, when the code compares it with the real clock. Safe: a wire-mapping test that never reads the clock. When the shipped code has the bug → `/fix-bug`.
2. **Random values** (low; medium when the shape can fail a validator): `Math.floor(Math.random() * 1e8)` in a phone number is sometimes short; a faker name with an apostrophe. Safe: an opaque id nobody asserts or validates.
3. **Fixed sleeps and time limits**, `expect(elapsed).toBeLessThan(100)` included. Safe: under fake timers; the wait is the behaviour (a TTL), with slack.
4. **Real network**, an SDK's default endpoint and telemetry included. Safe: loopback, a container, a tagged end-to-end suite.
5. **State shared between tests:** a module array or map never emptied, `process.env` not restored, a session fixture that tests change, a spy never restored (`clearMocks` clears calls, not the fake). Jest gives each file its own modules and environment, so there the leak stays inside the file.
6. **Async leaks:** `--forceExit` over open handles, fake timers never put back, a user action with no `await`, an interval never cleared. Whether the flag hides a red test: `suite-execution-scan` § 4.
7. **Parallel runs and platforms:** a fixed port or temp path, one database for several workers, `t.Parallel` beside `os.Setenv`, the order of a set or hash (JS maps and Python dicts keep order: safe), a locale or path separator.
8. **Browser tests** (low; medium when the suite is retried because of it): `waitForTimeout`, `networkidle`, `force: true`, `expect(await x.isVisible())` read once, CSS-chain selectors. Safe: `force` on a native control the app hides, with a reason.

**`order` line:** say whether any config shuffles. None: `NOT TESTED`, never "clean", and not a finding by itself.

## Proof

Change the one thing and run once: red before the fix, green after. Record the seed, `TZ`, date, workers or order.
§ 1: `TZ=Pacific/Kiritimati`, `TZ=America/St_Johns`, a date past the fixture's. § 2: three seeds, or the bad value by hand. § 3: twice the workers. § 4: network off. § 5: three shuffles, the test alone, then the pair. § 6: the open-handle report. § 7: two runs with no cleanup. § 8: repeat with retries off.

Only a timing race needs repeats: say `k of N`, or `p < 3/N`; never "stable". Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing, V67 to V69 and V73. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md). A retry, a longer sleep, a raised timeout or a skip is never the fix. A real race the test exposes → `/fix-bug`, with the test as its proof.

## Output

```
flake-source-scan: jest 30, playwright; context: no shuffle, clearMocks only, no network guard
1. test/stock-ledger.spec.ts:512                                      [report-with-fix]  high
   § 1 expiryDate '2026-12-31'; inventory.service.ts:88 compares it with now. Date set to 2027-01-01: 3 red.
   Fix: addDays(clock.now(), 90).
Verification: 14 candidates, 1 finding, 1 unconfirmed, 12 cleared
Class coverage: order NOT TESTED · § 1 checked (6 → 1) · § 2 checked · … · § 8 N/A (no browser tests)
```

`[report-with-fix]`: traced to an assertion and flipped, or certain by date. `[report-flagged]`: one link unproven, named with its command. The order line and all eight classes are printed: `checked`, `checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)` or `Live, unreviewed (n)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and tag it `self-verified`.
