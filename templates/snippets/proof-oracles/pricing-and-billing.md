# Proof oracles: business, prices, billing and money rules

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**Read the rule before the code**: the money policy, tax policy, ledger list, metric definition, lifecycle graph or route pairs. A rule with no source is `UNDECLARED`: `/business-fix` stops for the owner's decision, never a guess. Family **S** is a static fact with both ends, **P** a property test, **G** a golden file, **D** a database probe, **T** a tool exit, **R** a provider replay in test mode, **L** a live walk on a non-production environment.

- Drive the real path on the project's own database engine. A trigger, a `numeric` or a deferred constraint does not exist in a mock.
- A direct-SQL probe runs on a scratch database or inside `BEGIN; … ROLLBACK;`, never a shared or production one.
- **Money is compared exactly, in minor units.** `toBeCloseTo` or `abs(a - b) < 0.01` is the defect itself.
- A golden file is written before the fix and never regenerated in the change that fixes the code.
- An authority's preprod or a provider without credentials is `NOT-RUN (auth)`; live keys are never used.

Settled questions: [`../precedents/business.md`](../precedents/business.md).

## Harnesses

- **Policy corpus and properties** (V450–V453, V456, V458, V461, V463, V466, V475, V477): the
  property library already in the lockfile (fast-check 4.10.2 `fc.property` / `fc.commands`,
  Hypothesis 6.170.1 `@given` / `RuleBasedStateMachine`, jqwik, rapid 1.3.0); never added without
  asking (jqwik ≥ 1.10 mentions an "Anti-AI Usage Clause": read it before generating jqwik code).
  The tie corpus and the exponent list are fixed inputs, not generated ones. Money generators produce
  integer minor units with the currency's exponent from ISO 4217 (0 for JPY / KRW, 3 for KWD / BHD /
  OMR).
- **Golden files** (V454, V457–V459, V464, V467, V469–V473, V479): JSON, CSV or XML under the test
  directory, written from the rule (the policy row, the authority's worked example, a hand
  computation), committed with the failing test, compared exactly. A golden report day seeds the
  edge rows each variant names; a golden ledger lists `(entry, account, currency, amount)` tuples per
  scenario.
- **Replays and clocks** (V455, V465, V476): recorded webhook payloads replayed through the real
  handler duplicated and shuffled; `stripe events resend` and Stripe test clocks only in a test-mode
  sandbox with the project's test key (`NOT-RUN (auth)` without one; never a live key).

## Class variants

### V450. Money policy: tie corpus (`pricing-rule-scan` §1)

- every rounding call and library global (`Decimal.set`, `Big.RM`, `getcontext().rounding`, `Money.rounding_mode`); every service that rounds the amount kind (API, worker, invoice renderer, report, CSV / XLSX export, the web client); a money-library upgrade across a default change (Ruby `money` 6 → 7, 2026-07-31)
- pass: every path agrees with the declared mode and point on the corpus (one module with a declared half-up or half-away mode is the control, `precedents/business.md` § 2)

### V451. Unit drift: round trip (`pricing-rule-scan` §2)

- every writer and reader of a unit-bearing column; percent vs basis points vs fraction; major vs minor at a PSP boundary; a column whose unit depends on a type column; a hard-coded exponent for a 0- or 3-digit currency
- pass: each unit reads back equal through every reader (integer minor units with the exponent from the currency table are the control, § 6)

### V452. FX: pinned rate (`pricing-rule-scan` §3)

- every conversion site; a stored converted amount with its rate, time and source; a report that totals converted values; a refund of a converted charge
- pass: amounts unchanged after a rate change; A→B→A never gains (a documented single-currency product is the control, § 6)

### V453. Composition, eligibility, promotion currency, validity window (`pricing-rule-scan` §4, §6–§8)

- **Composition and eligibility**: permuting the same coupons does not change the total under an order-independent policy; `0 ≤ total ≤ undiscounted`; the threshold holds after every cart mutation; a fixed amount is never applied across currencies; the window holds at 23:59 and 00:01 business-zone time and at placement
- cart add / update / merge, quote, checkout, place-order revalidation, order edit, re-order, auto-applied promotions, referral codes, gift-card and loyalty burn, guest checkout, old API versions; expiry from a date-only input; the window checked at apply and at commit
- pass: the properties hold after every mutation and at both clock edges (a documented sequential policy with golden tests is the control)

### V454. Snapshot: catalog change (`pricing-rule-scan` §5)

- **Snapshot after a catalog change**: place an order, change the catalog price, refund and re-render: amounts unchanged
- refund, credit note, invoice re-render, recalculation, re-order, partial return of a bundle
- pass: historical documents unchanged (analytics that intend current prices are the control, § 19)

### V455. Proration and usage window (`pricing-rule-scan` §10, §13)

- **Proof**: a provider test clock across a plan change, or the formula golden at period day 1, 15 and the last day; a metering golden with a late event and one at 23:59 business-zone time
- upgrade, downgrade, quantity change, trial end, pause / resume, anchor change, renewal; metered usage at period close, late events, a period in another zone
- pass: the test clock or the formula golden agrees at day 1, mid-period and the last day; late events land per the declared rule (proration delegated to the platform is the control, § 9)

### V456. Anchor and periods (`pricing-rule-scan` §11, §12)

- **Anchor sequence and tiling**: from a day-31 anchor over 13 months across a leap February, every period starts on the clamped anchor day; generated periods tile the timeline (half-open, no gap, no overlap)
- `setMonth`, `AddDate(0, 1, 0)`, `replace(month=)`, adding months from the previous period's end; inclusive end-of-month bounds; `<=` on both ends of a filter
- pass: the anchor sequence clamps from the anchor and periods tile the timeline (date-fns `addMonths(anchor, n)`, `java.time`, Stripe `billing_cycle_anchor_config` are the control, § 9)

### V477. Conservation (`pricing-rule-scan` §9, `ledger-scan` §7)

- **Proof**: charge → partial refunds → full refund → dispute won / lost: Σ refunds ≤ captured, every account nets as expected to the minor unit, a re-fired reversal moves nothing
- line and order refunds; partial returns of a bundle; store-credit and wallet refunds; voids; chargebacks won and lost; partial capture; a re-fired reversal
- pass: net zero to the minor unit; Σ refunds ≤ captured (the provider bounding its own refunds is the control, § 26)
