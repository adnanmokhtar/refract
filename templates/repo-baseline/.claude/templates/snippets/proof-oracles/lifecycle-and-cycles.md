# Proof oracles: business, lifecycles and cycle pairs

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**Read the rule before the code**: the money policy, tax policy, ledger list, metric definition, lifecycle graph or route pairs. A rule with no source is `UNDECLARED`: `/business-fix` stops for the owner's decision, never a guess. Family **S** is a static fact with both ends, **P** a property test, **G** a golden file, **D** a database probe, **T** a tool exit, **R** a provider replay in test mode, **L** a live walk on a non-production environment.

- Drive the real path on the project's own database engine: a trigger, a `numeric` or a deferred constraint does not exist in a mock.
- A direct-SQL probe runs on a scratch database or inside `BEGIN; … ROLLBACK;`, never a shared or production one.
- **Money is compared exactly, in minor units.** `toBeCloseTo` or `abs(a - b) < 0.01` is the defect itself.
- A golden file is written before the fix and never regenerated in the change that fixes the code.
- An authority's preprod or a provider without credentials is `NOT-RUN (auth)`; live keys are never used.

Settled questions: [`../precedents/business.md`](../precedents/business.md).

## Harnesses

- **Policy corpus and properties** (V450–V453, V456, V458, V461, V463, V466, V475, V477): the property library already in the
  lockfile, never added without asking (jqwik ≥ 1.10 mentions an "Anti-AI Usage Clause": read it before generating jqwik code). The
  tie corpus and the exponent list are fixed inputs, not generated ones. Money generators produce integer minor units with the
  currency's ISO 4217 exponent (0 for JPY / KRW, 3 for KWD / BHD / OMR).
- **Database probes** (V460, V463–V466, V468, V481, V482): the project's engine, migrated to head; each probe rolled back, or in a
  throwaway schema. A deferred constraint is proven by a `COMMIT` that fails, not by the insert.
- **Graph** (V474, V482): `python3 -I -B .claude/skills/lifecycle-scan/scripts/status-graph.py <roots> --out=<run folder>/graph
  [--declared=<flows file>]` before and after the fix; the diff of `edges.tsv` and the report's LC lines is the oracle. It reads TS,
  Python, Ruby and SQL; `--self-test` covers them.
- **Replays and clocks** (V455, V465, V476): recorded webhook payloads through the real handler, duplicated and shuffled; `stripe
  events resend` and Stripe test clocks only in a test-mode sandbox with the project's test key (`NOT-RUN (auth)` without one; never a live key).
- **Cycle pairs and walks** (V478, V483, V484): the route inventory from product's `surface-map.py` or backend's `dto-types.py
  --routes` when installed, paired by `check-business-coverage` 0b; end to end through the project's own runner against a
  non-production URL, output under `${TMPDIR}`; a raw message captured through the mail library's test transport.

## Class variants

### V474. Graph diff (`lifecycle-scan` §1, §2, §3)

- the writers of a status: services, controllers, jobs, webhooks, admin panels, seeds, raw SQL, bulk updates, a provider sync; a state missing from the transition table; a declared lifecycle document
- pass: declared minus reachable states is the documented legacy list, every non-terminal state reaches a terminal one, declared and built edges agree on money entities (a declared reversal table and a locked legacy state are the control, § 29, § 30)

### V475. Cross-aggregate (`lifecycle-scan` §4)

- order and payment; shipment and order; subscription and invoice; return and refund; a crash or a retry between the two writes
- pass: a model-based run over the real handlers keeps the pair invariant after every step ("refund without return" as a written policy is the control, § 27)

### V476. Provider replay (`lifecycle-scan` §5)

- duplicated, reordered and late events; a subscribed type with no handler; a provider-status map applied without the graph
- pass: the same final state, every intermediate edge in the graph (an explicit ignore list and a re-fetch before deciding are the control, § 22)

### V478. Cycle pair (`check-business-coverage` §1, §2, §3, §6)

- every resource with a create, subscribe, invite, connect, share or start route; every send; every user-started job; every token kind; account and tenant lifecycle
- pass: the inverse, resend, status and recovery exist for the forward's role: forward → inverse end to end restores the state, a resend works after non-delivery, a status surface reaches the job's end, recovery completes after an expired token or a declined card (irrevocable actions, admin inverses for admin forwards and command POSTs are the control, § 23, § 40, § 41)

### V482. Transition history (`lifecycle-scan` §6)

- every setter, webhook and admin repair on order, payment, subscription, invoice, role and consent machines
- pass: one history row (actor, from, to, at) per transition, in its transaction; a rolled-back transition writes none (a low-stakes toggle is the control, § 31)

### V483. One-click unsubscribe (`check-business-coverage` §4)

- every marketing sender, campaign, newsletter and digest; the one-click endpoint without a session
- pass: both headers present and the POST unsubscribes (an ESP that injects the headers, read from a captured message, is the control, § 38)

### V484. Export and erasure (`check-business-coverage` §5)

- the account page, the settings page, an API-only path, an asynchronous request with an SLA
- pass: as the user, an export returns a machine-readable file; a deletion ends with login refused, PII gone from mutable tables and records of fact kept (mobile in-app deletion is mobile G7's, § 42)
