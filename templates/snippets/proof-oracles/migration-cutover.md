# Proof oracles: migration, moving the data and the traffic

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**V1 is the oracle**: the same input through both, compared under a declared normaliser, failing first on the pre-fix V2. Family **D** is a replay, **J** a side-effect journal, **M** a permission matrix, **R** a reconciler that must report seeded drift, **P** a property test with V1 as the model, **S** a static fact with the V1 line and the V2 line.

- V1 is the pinned snapshot: `GIT_OPTIONAL_LOCKS=0 git -C "$V1" archive "$PIN" | tar -x -C "$RUN/v1"`. Never a moving checkout, never a live V1 that sends real mail, never the production primary.
- Both sides run their real bootstrap on the same seed. V1 cannot boot: `Unconfirmed (V1 not bootable: <reason>)`.
- **V1 against V1 first**: 0 mismatches after normalising, else `blocked (no control-vs-control run)`.
- Compare with `behavior-diff.py`, one tolerance key per path, on business keys and not surrogate ids. `ignore` is legal only where two V1 runs differ. Status-only is not a comparison.
- No V1 tree: only guarantee classes can be proved; the rest is `Unconfirmed-solo`, "re-run with `--v1=<path>`".

Settled questions: [`../precedents/migration.md`](../precedents/migration.md).

## Harnesses

- **Seeded-drift reconciler** (V374, V375, V379, V385):
  - Copy a sample into scratch V1 and V2 stores.
  - Seed one row per drift class: a trailing space, case, sub-second, the last float digit, `''`/NULL, a zero date, `tinyint` 2, a NUL byte, double-encoded UTF-8.
  - Run the project's reconciler exactly as configured. Each class it does not report is a mask (`precedents/migration.md` § 15).
  - Tools: DVT 8.10.0 `data-validation validate row … --hash '*'` (RTRIM inside the hash; use `--comparison-fields` for exact values); pt-table-checksum for MySQL → MySQL only; Vitess VDiff; reladiff 0.6.0 (the archived `data-diff`, 2024-05-17, is not recommended).
- **Fault and flip drill** (V370, V374, V381, V382): run the backfill against a scratch copy, kill it at 50%, and resume. Run the flip under a write generator, then roll back after N V2 writes that include a new enum value and a new required field. Assert the counts on both stores.
- **Integrity gate** (V386–V388):
  - `test-integrity.py` on the port diff: `new-skip` and `undeclared-baseline-rewrite` rows fail it.
  - Run the V1-pinned test and golden set from the snapshot against V2.
  - Line coverage comes from the project's tool on both sides (FreshBrew used JaCoCo 0.8.9 for Java).
  - V1 branch coverage under the parity corpus comes from the V1 language's coverage driver. A PHP driver has not been measured here [K?].
  - Mutation testing on V1 (testing `mutation-probe` when installed: Stryker, PIT, mutmut) grades the corpus.
  - The CI log, as JUnit XML or the runner's summary, counts the executed V1-gated tests. A summary from the agent is not a log (`precedents/migration.md` § 20).

## Class variants

### V374. Backfill safety: backfill kill-resume (`data-cutover-orchestrate` §1–§2)

- kill at 50% then resume; a double run; a live update between the snapshot and the backfill; a tail range that stalls; throttling under load
- pass: no duplicates, no gaps, no newer row overwritten (a version or `updated_at` guard on the upsert), and the run resumes from its checkpoint

### V375. Reconciler strength: seeded drift (`data-cutover-orchestrate` §3, §6)

- a trailing space, case, sub-second, the last float digit, `''` vs NULL, a zero date, `tinyint(1)` holding 2, a NUL byte, double-encoded UTF-8, `_ci` duplicates, pgloader's default casts
- pass: the reconciler as configured reports every seeded row; each class it misses is listed as masked and Unconfirmed

### V376. Mapper agreement: two-path equality (`data-cutover-orchestrate` §4, §12)

- one row through the backfill mapper and through the dual-write mapper; a mapping change after the checkpoint started
- pass: both rows are structurally equal, and a mid-window mapping change triggers a re-backfill of the affected ranges

### V377. Old-id resolution (`data-cutover-orchestrate` §5)

- an old integer id in a URL, an API call, a webhook payload, an email link and payment-provider metadata, after an int → UUID change
- pass: every old form resolves (a unique `legacy_id` and a redirect or lookup)

### V378. Soft-delete semantics: soft-delete probe (`data-cutover-orchestrate` §7)

- **Proof**: lists, counts, unique checks and exports exclude soft-deleted rows as V1 did
- soft-deleted rows present in a list, a count, a unique check (V1's partial unique index) and an export; restore
- pass: V2 excludes them exactly where V1 did (soft-deleted rows filtered at backfill with a reason is the control)

### V379. Load anomalies: pre-load anomaly counts (`data-cutover-orchestrate` §8)

- orphans per FK (`LEFT JOIN … WHERE parent.id IS NULL`); duplicates per natural key (`GROUP BY … HAVING count(*) > 1`, also under `lower()`)
- pass: each class is counted before load and has a recorded decision; nothing is dropped silently by `ON CONFLICT DO NOTHING`

### V380. Sequence reset: first insert after load (`data-cutover-orchestrate` §9)

- every table loaded with explicit ids
- pass: the first V2 insert per table succeeds (`setval` / `RESTART` ran; pgloader resets by default, a hand-written COPY does not)

### V381. Fenced flip: flip under load (`data-cutover-orchestrate` §10)

- the read flip gated on checkpoint-complete **and** reconcile-green; the write flip under write load with version-token fencing or a pool pause plus revoke
- pass: lost = 0 and duplicated = 0 across the flip

### V382. Reversibility: rollback rehearsal (`data-cutover-orchestrate` §11; `cutover-routing-scan` §4)

- roll back after N V2 writes, including a new enum value and a new required column; V1 workers, caches and crons kept warm until the soak ends; the flag reversible in one step; the point of no return named and signed
- pass: V1 serves the V2-written rows after one flag change, and no V1 object is dropped in the release that flips writes

### V383. Façade routing: façade route probe (`cutover-routing-scan` §1)

- each ledger route on the declared side; per method; prefix vs exact match; a sub-path under a migrated prefix that V2 does not serve
- pass: every probe lands on the declared side

### V384. Session crossing (`cutover-routing-scan` §2)

- **Proof**: a session from either side is valid on the other; CSRF and logout hold
- a V1 session used on V2 and the reverse; the cookie name, domain, path and `SameSite`; the session serialisation format; JWT keys and claims; the CSRF token source; logout on one side
- pass: identity carries across both halves on every route both serve during the window (`precedents/migration.md` § 19)

### V385. Comparator blind spots: comparator self-check (`parity-proof-scan` §5)

- one seeded mismatch per tolerance key in the tolerance file; both sides raising different errors; a status-only comparison; a presence change under `structural`; an `ignore` wider than the V1-vs-V1 noise; a loosening committed without an ADR
- pass: `behavior-diff.py` reports every seed, and both-raise with different errors is a mismatch

### V386. Tests kept: V1-pinned integrity (`parity-proof-scan` §1)

- the port diff against the V1-pinned set: edited tests, added `skip` / `xit` / `@Disabled` / `pytest.mark.skip` / `t.Skip`, re-recorded goldens (`-u`, `--update-snapshots`, `UPDATE_GOLDEN`), build-config excludes (a Surefire exclusion, a conditional skip on the runtime), removed assertions
- pass: the V1-pinned set runs unmodified against V2, `test-integrity.py` reports no `new-skip` or `undeclared-baseline-rewrite`, and line coverage drops ≤ 5 points (a test moved 1:1 with a mapping is the control)

### V387. Corpus reach: V1 branch floor (`parity-proof-scan` §2)

- V1 branch coverage under the parity corpus; the unreached branches; surviving V1 mutants under the corpus
- pass: coverage meets the declared floor, every unreached branch is listed with a witness input or a reason, and an input count alone (halt 2's floor of 30) is never the floor

### V388. Parity suites ran: V1-gated execution (`parity-proof-scan` §4 → testing `suite-execution-scan` §2c)

- each `v1` row of `gated-suites.tsv` (`HAS_V1 ? describe : describe.skip`, `process.env.V1_REPO_PATH`, `skipif(not os.environ…V1…)`); the CI job that runs the file and its `env:`; a second job that sets the variable for another suite (the decoy)
- pass: the CI run backing the parity claim executed k > 0 tests from every gated suite the claim rests on, with the variable set by that job; otherwise each dependent claim is `NOT-RUN` and the verdict is at most GO-UNVERIFIED (`precedents/migration.md` § 25)
