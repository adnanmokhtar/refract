# Proof oracles: product, tracking plan and plan facts

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Each class is a **join** of two lists (served routes and calls, plan and call sites, catalog and gates and pricing copy, criteria and tests). Family **S** is a static fact with both ends, **T** a tool exit, **U** a test that fails first, **L** a live probe.

- Run the project's own control first (a route-parity test, typed routes, a generated client, a typed event union). When it covers the class, print `controlled (<control>)` and extend it.
- A vendor CLI that needs a login is `NOT-RUN (auth)`; never `ampli status -u`.
- Parse a Gherkin dry run: `cucumber-js --dry-run` exits 0 with undefined steps.
- A name built at run time is `unresolved (k sites)`, never a mismatch. A load test, restore drill or on-call rule is `UNVERIFIED` from a file alone.

Settled questions: [`../precedents/product.md`](../precedents/product.md).

## Harnesses

- **Plan diff and names** (V413, V414): `python3 -I event-inventory.py --plan=<plan>` (tracking-plan-scan
  pack script) writes the inventory and the diff under `${TMPDIR}`; exit 2 is the failing state.
  Where a codegen plan is installed, its offline status check is the stronger oracle (Ampli `ampli
  status` without `-u`; `avo status` after `avo pull`) and is `NOT-RUN (auth)` without credentials.
- **Fake sink** (V415, V416): replace the analytics client at its module edge with a recorder; drive
  the real component or handler; assert the recorded events per trigger. Variants run the failure
  path (the write rejects), StrictMode double effects, a re-render, a dialog opened twice, and both
  the client and the server leg with and without a shared `event_id`.
- **Compile-time unions** (V417, and the T tier of V409/V410/V419): type the event name, the route
  and the gate key as the declared union; a scratch file with one wrong literal must fail `tsc
  --noEmit --incremental false`.
- **Catalog matrix** (V418–V420): one parametrised test over the catalog's plans × keys, calling the
  real server gate (guard, policy, middleware) and the UI gate with a user on each plan; the pricing
  source and the billing config are loaded from their files and compared per plan × feature. EN §6
  live checks (Stripe CLI trigger with more than 10 features) need a test key and are `NOT-RUN
  (auth)` without one.

## Class variants

### V413. Plan drift: plan diff (`tracking-plan-scan` §1, §2, §4)

- an SDK call; a wrapper call; a generated-function call; a direct SDK call bypassing codegen; a server-side SDK call; a plan filtered by source; a missing required key; an extra key; a nested object key; a `/define-success` metric event
- pass: `event-inventory.py --plan` exits 0 (auto-tracked page views are the control, `precedents/product.md` § 10)

### V414. Name drift: name cluster (`tracking-plan-scan` §3)

- **Proof**: after case, separator and tense normalisation each cluster holds one spelling, or the plan declares the variants distinct
- case (`SignUp` vs `signup`); separator (`signup_completed` vs `Signup Completed`); tense (`Complete` vs `Completed`)
- pass: one spelling per cluster (two declared-distinct events are the control, `precedents/product.md` § 12)

### V415. Fires before the outcome: fake sink (`tracking-plan-scan` §5)

- `onClick`; before the `await` of the write; in both `then` and `catch`; a `useEffect` on submit state; server-side before commit; a revenue conversion with `value` sent to an ad platform on checkout creation
- pass: a failed write emits 0 outcome events, a confirmed one exactly 1 (a `…Started` event on click is the control, `precedents/product.md` § 14)

### V416. Duplicate firing: fake sink count (`tracking-plan-scan` §6)

- **Firing count**: with a fake sink, one trigger emits the specified count under StrictMode, re-render, re-open and client + server legs
- effect dependencies on an unstable callback; an impression in the render body; a StrictMode double effect; client and server legs without a shared event id
- pass: the specified count per trigger (once per open, repeated across two opens, is the control, `precedents/product.md` § 15)

### V417. Untyped channel: compile-time union (`tracking-plan-scan` §7)

- **Typed event channel**: the tracking entry point accepts only the declared names and property types; a misspelt name fails `tsc` or the codegen check
- a wrapper typed `name: string`; properties typed `Record<string, unknown>`; a direct SDK call beside the typed wrapper
- pass: a misspelt name and a wrong property type each fail `tsc` or the codegen check

### V418. One plan fact, two values: two-ended fact (`entitlement-consistency-scan` §1)

- a limit (seats, projects); a price; an included feature; "unlimited" vs a cap; per-locale pricing copy
- pass: one value per plan × feature across every source (a grandfathered plan and a documented fair-use cap are the control, `precedents/product.md` § 20)

### V419. Gate key outside the catalog, or entitlement with no gate: catalog matrix (`entitlement-consistency-scan` §2, §4, §5)

- a typo failing open; a typo failing closed; a key from another key family under split guards; a catalog key with no gate; a gate only in the UI; a gate on one of the two routes serving the feature
- pass: every cell returns the catalog's decision on the server and in the UI (split guards admitting each other's keys are the control, `precedents/product.md` § 18)

### V420. Plan name in a feature check: plan-name independence (`entitlement-consistency-scan` §3)

- **Proof**: adding a plan to the catalog with an entitlement grants it through the catalog; no feature check names a plan
- `===`; `in [...]`; `switch (plan)`; Python, Ruby, Go and Dart forms; an enum member (`Plan.pro`)
- pass: a plan added to the catalog gets access through the catalog alone (a literal inside the central plan map, a migration or a seed is the control, `precedents/product.md` § 19)

### V421. Billing wiring: per-mode resolution and sync (`entitlement-consistency-scan` §6)

- **Proof**: runtime source resolves prices by `lookup_key` or per-mode config; the entitlement sync pages past the summary's 10 items and revokes
- a `price_…` / `prod_…` literal in checkout code; a summary-webhook handler with no paging; a sync with no revoke path
- pass: ids resolve per mode, and the sync handles more than 10 entitlements and a removal (ids in seeds and tests are the control, `precedents/product.md` § 21)
