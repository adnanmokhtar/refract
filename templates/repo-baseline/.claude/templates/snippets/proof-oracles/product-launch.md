# Proof oracles: product, launch readiness and criteria

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Each class is a **join** of two lists (served routes and calls, plan and call sites, catalog and gates and pricing copy, criteria and tests). Family **S** is a static fact with both ends, **T** a tool exit, **U** a test that fails first, **L** a live probe.

- Run the project's own control first (a route-parity test, typed routes, a generated client, a typed event union). When it covers the class, print `controlled (<control>)` and extend it.
- A vendor CLI that needs a login is `NOT-RUN (auth)`; never `ampli status -u`.
- Parse a Gherkin dry run: `cucumber-js --dry-run` exits 0 with undefined steps.
- A name built at run time is `unresolved (k sites)`, never a mismatch. A load test, restore drill or on-call rule is `UNVERIFIED` from a file alone.

Settled questions: [`../precedents/product.md`](../precedents/product.md).

## Harnesses

- **Typed records** (V422–V426): `python3 -I readiness-score.py --repo=<repo> --feature=<slug>
  [--evidence=<tsv>] --rule=<id>`; exit 2 is the failing state, 0 the closed one. Its `--self-test`
  covers every LR/SC variant below. The script evaluates `file` and `doc-field` rules itself and
  accepts `ledger`, `tool` and `runtime` results only from the evidence TSV written in this run.
- **Spec trace** (V427–V429): the id join is `rg -o` over the spec roots and the test globs
  (acceptance-criteria-check pre-flight); inside a delivery run, `python3 -I
  .claude/scripts/trace-matrix.py <run_id>` instead. Gherkin: `npx --no-install cucumber-js
  --dry-run --format usage-json:${TMPDIR}/usage.json`, `behave --dry-run -f steps.usage` and `-f
  steps.missing`. EARS: `python3 -I .claude/scripts/ears-lint.py <requirements.md>`.

## Class variants

### V422. Success definition incomplete: typed success fields (`launch-readiness` PRR-LR-1, PRR-LR-5, PRR-LR-6)

- a field missing; a field holding the template placeholder; a review date in the past; an owner named as a group or a team handle; a baseline with no date; a threshold with no number; a fatal × high assumption past expiry with no decision
- pass: `readiness-score.py --rule=<id>` exits 0 for each rule (a rule N/A with a stated reason is the control, `precedents/product.md` § 24)

### V423. Metric not live: static and runtime (`launch-readiness` PRR-AN-2)

- the metric's event never fired; the counter-metric's event never fired; the query returns NO-DATA; the newest row is older than the freshness window (STALE); no query access (UNVERIFIED, never PASS)
- pass: AN §2 quiet for the metric events, and a recorded query run (timestamp, row count) where a query lane exists

### V424. Rollback unexercised: rollback record (`launch-readiness` PRR-RB-1)

- **Proof**: the success file holds a rollback record (environment, ISO time, result) and lists every irreversible emission, or `none`
- no record; a record with no environment, time or result; a template record; emissions not listed
- pass: the record is typed and the emissions are listed or `none` (the drill itself stays external, `precedents/product.md` § 23)

### V425. Scorecard below target: scorecard level (`launch-readiness`, PR-SC-1)

- a FAIL at the target level; an UNVERIFIED rule counted as PASS; a ledger row citing a missing or stale report; a tool row with no exit code; a rule removed from the table; N/A with no reason; a beta graded against gold
- pass: every rule at or below the stage's target is PASS or N/A with a reason, and the verdict is READY (`precedents/product.md` § 25, § 28, § 29)

### V426. Ownerless feature: owner coverage (`launch-readiness` PRR-OWN-1, PR-SC-2)

- no CODEOWNERS; a CODEOWNERS under `.github/` or `.gitlab/` (dot-directories a shell `**` does not enter); a pattern that misses one of the feature's paths; a `*` rule naming a bot only; `catalog-info.yaml` with no `spec.owner`
- pass: every feature path is covered by a human or team owner

### V427. Untested or stale criterion: id-anchored trace (`acceptance-criteria-check` §1, §2)

- an id in a test title; an id in a tag (`@AC-12`, Playwright `tag`); an id in a comment only; an id prefix from an external tracker; a spec id format the project defines (`FR-012`, `REQ-7`)
- pass: every criterion id is in a test that asserts it, and every id a test cites exists in a spec (a tracker-prefixed id resolved by prefix is the control, `precedents/product.md` § 35)

### V428. Gherkin glue: dry-run usage (`acceptance-criteria-check` §3)

- an undefined step; an unused step definition; an ambiguous step; a step used only under a tagged-out feature
- pass: the parsed usage output lists 0 undefined, 0 ambiguous and 0 unused outside tagged-out features (`precedents/product.md` § 32)

### V429. Unverifiable criterion: EARS shape (`acceptance-criteria-check` §4)

- **Proof**: `ears-lint.py <requirements.md>` exits 0 for run-ledger specs; a prose spec passes the four manual tests (falsifiable, observable, bounded, singular)
- no EARS keyword; a vague word in the SHALL clause; a story with no IF-THEN criterion; a compound criterion; a numeric bound with no unit, percentile, measurement point or load condition
- pass: `ears-lint.py` exits 0 on a run-ledger spec; every prose criterion names its refuting observation (a bounded adjective is the control, `precedents/product.md` § 33)
