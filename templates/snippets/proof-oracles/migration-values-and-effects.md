# Proof oracles: migration, values, transactions, side effects and schedules

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

**V1 is the oracle**: the same input through both, compared under a declared normaliser, failing first on the pre-fix V2. Family **D** is a replay, **J** a side-effect journal, **M** a permission matrix, **R** a reconciler that must report seeded drift, **P** a property test with V1 as the model, **S** a static fact with the V1 line and the V2 line.

- V1 is the pinned snapshot: `GIT_OPTIONAL_LOCKS=0 git -C "$V1" archive "$PIN" | tar -x -C "$RUN/v1"`. Never a moving checkout, never a live V1 that sends real mail, never the production primary.
- Both sides run their real bootstrap on the same seed. V1 cannot boot: `Unconfirmed (V1 not bootable: <reason>)`.
- **V1 against V1 first**: 0 mismatches after normalising, else `blocked (no control-vs-control run)`.
- Compare with `behavior-diff.py`, one tolerance key per path, on business keys and not surrogate ids. `ignore` is legal only where two V1 runs differ. Status-only is not a comparison.
- No V1 tree: only guarantee classes can be proved; the rest is `Unconfirmed-solo`, "re-run with `--v1=<path>`".

Settled questions: [`../precedents/migration.md`](../precedents/migration.md).

## Harnesses

- **Property with V1 as the model** (V360, V363–V365, V368):
  - fast-check 4.10.2: `fc.assert(fc.property(gen, async x => expect(norm(await v2(x))).toEqual(norm(await v1(x)))))`, with V1 called over HTTP or as a subprocess (`php -r`) of the snapshot.
  - Hypothesis 6.170.1: `@given(...)`; for stateful flows, `RuleBasedStateMachine` with V1 as the model.
  - Generators must hit the class boundaries in the variant list. Default strategies rarely reach `-2.5`, `0.285` or `İ`.
  - A property that never fails on the pre-fix V2 proves nothing.
- **Side-effect journal** (V371):
  - Point both sides' SMTP at Mailpit (v1.31.6; REST under `/api/v1/`) and their outbound HTTP at WireMock (3.13.2; `GET /__admin/requests`, `/__admin/requests/unmatched`).
  - Tap the queue: a recording consumer on a Testcontainers broker, or a snapshot of the outbox table.
  - Diff the audit and activity tables on business keys, `EXCEPT` both directions.
  - Normalise ids and times with identity-preserving tokens: the same input gives the same token.
  - A Laravel V1 inside its own test suite can capture with `Mail::fake()` / `Http::fake()` [K?: unmeasured here].
- **Fault and flip drill** (V370, V374, V381, V382): run the backfill against a scratch copy, kill it at 50%, and resume. Run the flip under a write generator, then roll back after N V2 writes that include a new enum value and a new required field. Assert the counts on both stores.

## Class variants

### V363. Money parity: money property (`semantics-parity-scan` §1–§3; precision on the wire → V339)

- x.5 at each scale, positive and negative (PHP `round(-2.5)` −3 vs JS `Math.round(-2.5)` −2); `0.285` under PHP 8.4 vs earlier; `1.005` through `toFixed`; per-line vs per-total tax on many-line carts; allocation remainders (100.00 three ways); 1e15 + cents; ids above 2^53; MySQL DECIMAL vs DOUBLE and Postgres `round(numeric)` vs `round(double)` when the arithmetic moved into SQL
- pass: V2(x) == V1(x) exactly on every stored, charged or reported amount, and parts sum to the total (display-only rounding is the control, `precedents/migration.md` § 11, § 33)

### V364. Integer parity: integer property (`semantics-parity-scan` §4)

- negative dividend and divisor; zero; Python `//` and `%` (floor) vs JS, Java and Go (truncate); PHP `intdiv` vs `/` (float); overflow bounds where V1 promoted to big integers
- pass: quotient and remainder agree on every sign combination, and overflow fails the same way

### V365. String parity: string property (`semantics-parity-scan` §5)

- ASCII, Latin-1, combining marks (NFC vs NFD), emoji (surrogate pairs at a length limit), Turkish İ/ı, RTL, Arabic-Indic digits in numeric fields; `strlen` (bytes) vs `.length` (UTF-16 units); `strtolower` vs `toLowerCase`; regex flavour (`\d` Unicode vs ASCII, `$` before a trailing newline, lookbehind under RE2); `array_search` 0 vs `false`; `substr` with negative arguments; `explode` with a limit
- pass: length checks, case folds, slices, splits and matches agree on every input (an ASCII-only field by validated contract is the control)

### V368. Time parity: clock property (`semantics-parity-scan` §8; time binding in one codebase → V347)

- **Proof**: instants and dates agree across DST, month end, Feb 29 and server `TZ` ≠ UTC
- DST forward and back; end of month (`addMonth` on the 31st); Feb 29; server `TZ` ≠ UTC on either side; a non-UTC user zone; ISO week 53; `Carbon::parse` / `strtotime` leniency vs `new Date` / Day.js strict parsing; JS months 0-indexed
- pass: the same instant and the same calendar date on both sides at every point (UTC end to end on both is the control)

### V370. Transaction parity: crash and race probe (`semantics-parity-scan` §10 → database `transaction-scan`)

- **Proof**: a crash mid-write and two concurrent writers leave the same state on both sides
- a crash mid-write on a path V1 wrapped in a base-service `DB::transaction`; two concurrent writers on one row; a `lockForUpdate` dropped in the port; MySQL REPEATABLE READ → Postgres READ COMMITTED on a read-modify-write
- pass: no partial write and no lost update on V2 where V1 had none

### V371. Effect parity: effect journal (`side-effect-parity-scan` §1, §2, §5; `cutover-routing-scan` §3)

- create, update, delete and restore per entity; bulk paths; queued vs sync; effects declared by observers, `$dispatchesEvents`, `booted()` closures, traits (`LogsActivity`, `Searchable`, `Notifiable`) and DB triggers, procedures, generated columns and cascades; shadow and dual-run modes
- pass: the (entity, verb) effect multiset is equal; in shadow mode the candidate emits **zero** external effects; no effect fires before commit where V1 waited for it (an effect moved to a V2 subscriber in another module, read and cited, is the control)

### V372. Hidden consumers: consumer inventory (`side-effect-parity-scan` §3)

- every non-app DB user and grant; views; scheduled exports; report SQL; BI extracts; partner file drops; queries in other repositories against V1 table names; reads seen in `pg_stat_statements` or the general log over a window
- pass: each consumer maps to a V2 contract or a compatibility view, or has a dated retirement with its owner's sign-off

### V373. Schedule parity: schedule equality (`side-effect-parity-scan` §4)

- each V1 `schedule:list` entry and queue consumer; cron expression, time zone, overlap guard (`withoutOverlapping`), one-server rule (`onOneServer`); a job moved to a k8s `CronJob`; BullMQ `repeat`; `@Cron` / `@Interval`
- pass: a V2 entry with the same expression, zone and overlap rule for every V1 entry, plus one dry run each on a snapshot
