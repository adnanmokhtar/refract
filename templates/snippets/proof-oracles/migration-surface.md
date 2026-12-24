# Proof oracles: migration, routes, guards, rules and shapes

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**V1 is the oracle**: the same input through both, compared under a declared normaliser, failing first on the pre-fix V2. Family **D** is a replay, **J** a side-effect journal, **M** a permission matrix, **R** a reconciler that must report seeded drift, **P** a property test with V1 as the model, **S** a static fact with the V1 line and the V2 line.

- V1 is the pinned snapshot: `GIT_OPTIONAL_LOCKS=0 git -C "$V1" archive "$PIN" | tar -x -C "$RUN/v1"`. Never a moving checkout, never a live V1 that sends real mail, never the production primary.
- Both sides run their real bootstrap on the same seed. V1 cannot boot: `Unconfirmed (V1 not bootable: <reason>)`.
- **V1 against V1 first**: 0 mismatches after normalising, else `blocked (no control-vs-control run)`.
- Compare with `behavior-diff.py`, one tolerance key per path, on business keys and not surrogate ids. `ignore` is legal only where two V1 runs differ. Status-only is not a comparison.
- No V1 tree: only guarantee classes can be proved; the rest is `Unconfirmed-solo`, "re-run with `--v1=<path>`".

Settled questions: [`../precedents/migration.md`](../precedents/migration.md).

## Harnesses

- **Differential replay** (V358, V361, V362, V366, V367):
  - Generate the corpus from the lanes: every live V1 route key from `paired-inventory`, each V1 FormRequest rule's boundaries, each error path in the contract.
  - Send it to both bases with the same seeded data, recording status, headers and body.
  - Compare with `behavior-diff.py` and a tolerance file whose every `ignore` path came from the V1-vs-V1 run.
  - Record replay (GoReplay's middleware, Keploy record and replay with downstream mocks) is optional; it is never the only proof of a write route. GoReplay OSS has been frozen since 1.3.3 (2021-10-06); Keploy 3.6.141 (2026-10-18) mocks downstreams, which also isolates effects.
  - oasdiff compares declared specs only; a lenient server passes it.
- **Permission matrix** (V359):
  - Take the cells from the I-AUTHZ lane: each role (anonymous, owner, non-owner, other tenant, suspended, API token, session), × each route of the feature, × HEAD and OPTIONS.
  - Generate one test per cell and run it on both sides.
  - The V1 ability table can come from spatie's `permission:show` (8.3.0), which reads the database, so run it on the restored copy. Without one, the matrix stays static.
- **Property with V1 as the model** (V360, V363–V365, V368):
  - fast-check 4.10.2: `fc.assert(fc.property(gen, async x => expect(norm(await v2(x))).toEqual(norm(await v1(x)))))`, with V1 called over HTTP or as a subprocess (`php -r`) of the snapshot.
  - Hypothesis 6.170.1: `@given(...)`; for stateful flows, `RuleBasedStateMachine` with V1 as the model.
  - Generators must hit the class boundaries in the variant list. Default strategies rarely reach `-2.5`, `0.285` or `İ`.
  - A property that never fails on the pre-fix V2 proves nothing.

## Class variants

### V358. Route, shape and silent-default parity: route-list replay (`surface-parity-scan` §1, §2, §9)

- every live V1 route × method, resource routes expanded per action; `Route::fallback` and catch-alls; HTML-form method spoofing (`_method=PUT`); HEAD and OPTIONS derived from GET
- trailing slash on and off; array query in both syntaxes (`a[]=1&a[]=2` and `a=1&a=2`); mixed-case paths; a lost param constraint (`whereNumber`); `page` 0, 1 and last+1; every optional param and body field omitted (page size, sort, currency, locale, boolean and ORM attribute defaults)
- pass: no V1 route 404s on V2; the status class, the default page size and sort and the omitted-field values agree, or each difference is an ADR row with `changes_baseline` (a dead V1 route with an ADR is the control, `precedents/migration.md` § 2)

### V359. Guard parity: permission matrix (`surface-parity-scan` §3–§5; widening and tenant scope → security)

- each role including anonymous; owner vs non-owner; another tenant; a suspended user; API token vs session; HEAD and OPTIONS; class-level and global guards (`APP_GUARD` with `@Public()`); FormRequest `authorize()`; policies; global scopes and soft-delete scopes on read paths
- pass: V2 ⊆ V1 on every cell (no widening), V1 ⊆ V2 or an ADR (no undeclared narrowing), and the cross-tenant cell is refused on both sides (a guard moved to the gateway, read and cited, is the control)

### V360. Vocabulary parity: enum round trip (`surface-parity-scan` §6)

- every V1 value through parse → store → serialise on V2, on the **wire**, **stored** and **label** forms separately; an unknown value from V1 consumers; integer-mapped Rails enums; ordinal JPA enums; MySQL `ENUM` `''` (the invalid-value index); `dto-types.py --routes` ENUM `member=value` against the V1 `case X = 'x'`
- pass: every V1 value round-trips unchanged, every V2-only value is tolerated by V1's consumers, and a label-only change is low (a V2-only value with tolerant consumers is the control)

### V361. Rule parity: boundary corpus (`surface-parity-scan` §7; coercion in one codebase → V341)

- empty, whitespace-only, leading and trailing spaces (V1's global `TrimStrings`), `""` vs `null` (V1's `ConvertEmptyStringsToNull`), max ±1 in bytes **and** characters, multibyte, `null`, wrong type, an unknown key (`whitelist` / `forbidNonWhitelisted` vs `$request->validated()`), a duplicate under a unique rule including a soft-deleted row, `sometimes` vs `required`, date formats
- pass: accept/reject agrees **and** the stored value agrees per field; a global V1 pipe missing in V2 is one finding with N fields (`precedents/migration.md` § 27, § 29)

### V362. Error parity: error corpus (`surface-parity-scan` §8; `parity-proof-scan` §3; envelope correctness → backend V345)

- every contract error path: validation (422 vs 400, all errors vs first, `errors.<field>` vs `message[]`), not-found (404 vs 200 `null`), conflict, auth (401 vs 403), throttling, a V1 bug that V2 "fixed"
- pass: status, `code` and field keys agree (message text tolerated), or the difference is an ADR plus `changes_baseline` and a "Known V1 bugs" row (`precedents/migration.md` § 3, § 31)

### V366. Order parity: order-sensitive list diff (`semantics-parity-scan` §6)

- data with ties on the sort key; mixed case under MySQL `_ci` vs Postgres deterministic collations; nulls first vs last; pagination across ties; a V1 query with no `ORDER BY` that relied on InnoDB PK order; `->first()` without an order
- pass: the full order agrees wherever a consumer depends on it, and pagination returns every row once (an order the contract declares unspecified with no consumer is the control, `precedents/migration.md` § 7)

### V367. Presence parity: presence diff (`semantics-parity-scan` §7)

- an empty list, an empty map (`json_encode([])` gives `[]`), a non-sequential array after `unset`, a null relation, an absent optional, `"0"`, `false`, `0`, `12.0` vs `12`
- pass: each field renders with the same presence and shape on both sides, or every consumer is proven presence-tolerant

### V369. Catalog parity: plural render (`semantics-parity-scan` §9 → frontend `i18n-scan`; `catalog-parity.py --v1` supplies the rows)

- each key × locale × count {0, 1, 2, 3, 11, 100}; Laravel pipe forms and `{0}` / `[1,19]` / `[20,*]` ranges vs CLDR categories (Arabic: zero one two few many other); `:name` vs `{{name}}`; a missing key (Laravel returns the key); the fallback locale; RTL
- pass: every count renders the form V1 rendered, or the form CLDR requires where V1 was wrong (an ADR row); placeholders match
