# Proof oracles: business, tax and invoices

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
- **Database probes** (V460, V463–V466, V468, V481, V482): a testcontainer or the CI database service
  of the project's engine, migrated to head; each probe in a transaction rolled back after the
  assertion, or a throwaway schema. A deferred constraint is proven by a `COMMIT` that fails, not by
  the insert.
- **Authority validators** (V462, V480): the validator the project vendors: KoSIT validator 1.6.3
  with the XRechnung configuration 3.0.2 (`java -jar validator-<v>-standalone.jar -s scenarios.xml -r
  <repo> -o <out> <invoice.xml>`, non-zero exit on reject; read `--help`), Peppol BIS 3.0.21
  Schematron through Saxon-HE, the ZATCA SDK (flags `[K?]`, proprietary terms: `NOT-RUN` unless
  vendored), an authority preprod (`NOT-RUN (auth)` offline). Output under `${TMPDIR}`.

## Class variants

### V457. Golden invoices (`tax-invoice-scan` §4, §5, §11)

- cart, checkout, invoice, credit note, PDF, e-invoice builder, refund, report: tax is often computed in four places; domestic, exempt and reverse-charge buyers; a re-render after a settings change
- pass: every path reproduces the golden document (per-line rounding the national rule allows and the policy declares is the control, § 3)

### V458. Rate change (`tax-invoice-scan` §1)

- **Rate change at the tax point**: a golden invoice dated the day before and the day after a rate change keeps its own rate after re-render
- a rate table edited in place; a rate resolved at render; the rate not stored on the line; the admin edit path of the rate table
- pass: each document keeps its tax-point rate (a single-jurisdiction dated config with the rate on each line is the control, § 7)

### V459. Base matrix (`tax-invoice-scan` §2, §3)

- **Proof**: discount × shipping × inclusive / exclusive × exempt through the real tax function equals the golden matrix
- discount before / after tax; shipping in / out of the base; inclusive applied twice; back-out as `price × rate`; the inclusive flag missing on one path
- pass: the matrix equals the golden (a tax engine called with the address and the tax code is the control, § 8)

### V460. Issued immutability (`tax-invoice-scan` §7)

- **Proof**: an edit of an issued document's financial content through each writer (service, admin, bulk, raw SQL) is rejected; the only path is a credit note; a draft stays editable
- service update, admin panel, bulk update, raw SQL, a delete route, a PDF regeneration that rewrites amounts
- pass: every financial edit of an issued document is rejected (a draft edit and a `sent_at` / `pdf_url` update are the control, § 15)

### V461. Credit-note bound (`tax-invoice-scan` §8)

- **Proof**: a credit note carries its original's id; crediting 60 % twice is rejected on the second
- a credit note without its original's id; two concurrent credits; a return receipt; a partial credit after a partial refund
- pass: Σ credits ≤ original, enforced in the credit's transaction

### V462. Validator exit (`tax-invoice-scan` §4, §6, §9, §10)

- **Proof**: a document generated by the real builder passes the authority's validator offline (exit 0), including a foreign-currency document's national-currency tax
- each standard the builders emit; a foreign-currency document; a zero-rated line with its exemption reason; a credit note; the first and the N-th document of a chain
- pass: the authority's validator exits 0 on each (`NOT-RUN` offline for a preprod-only authority, never PASS)

### V480. Chain continuity (`tax-invoice-scan` §10)

- **Proof**: over N issues from one issuer: one chain, no reused previous hash or UUID, a contiguous counter, the previous value read from the persisted last document; a retry does not regenerate it
- issue, retry, resubmission, parallel issuers, the first document of a device or certificate
- pass: one chain, no reuse, contiguous counter (an authority without chaining is the control: cite its spec)
