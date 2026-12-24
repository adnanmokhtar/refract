# Proof oracles: testing, flaky tests and doubles that lie

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

The question is whether the suite stays green while something is wrong. Probe on a scratch branch or worktree, never commit the probe, and prove the restore with `git diff --exit-code` on the probed files. A fix never weakens an assertion, raises a timeout or skips a test to get green. Settled questions: [`../precedents/testing.md`](../precedents/testing.md).

## Oracles

- **Break the SUT** (V54–V56, V59, V60, V71, V73): The function the test claims, made to return a wrong value of the right type (a constant, `0`, `''`, `[]`, the wrong enum member, an off-by-one), leaves the test green before the fix and turns it red after. Never a `throw`: a throwing body fails even an existence-only test
- **Perturbation** (V67–V69): Changing what should not matter, order, `TZ`, the date, the seed, the network, workers, CPU load, fails the test before the fix and not after
- **Repeat-run bound** (V65, V67–V69 fallback): No failure in N runs states `p < 3/N` at 95%, never "not flaky"

## Perturbation and the repeat-run bound

| Perturb | Command |
|---|---|
| Order | `vitest run --sequence.shuffle --sequence.seed=N` · `jest --randomize --seed=N` (within a file only) · pytest-randomly `-p randomly --randomly-seed=N` · `go test -shuffle=on -count=1` · JUnit `-Djunit.jupiter.testmethod.order.default='org.junit.jupiter.api.MethodOrderer$Random'` · `rspec --order rand:N`, `--seed N --bisect` · the victim alone vs in the suite |
| Clock and zone | `TZ=Pacific/Kiritimati` (UTC+14) · `TZ=America/St_Johns` (half hour) · `TZ=Pacific/Chatham` (+12:45) · `TZ=America/Santiago` (2026-09-06 00:00 does not exist) · `faketime '2028-02-29 23:59:59' <cmd>` (libfaketime 0.9.13; not for Go: inject a clock) |
| Locale | `LANG=tr_TR.UTF-8 LC_ALL=tr_TR.UTF-8` |
| Network | `pytest --disable-socket --allow-hosts=127.0.0.1,::1` (pytest-socket) · `unshare -rn sh -c 'ip link set lo up; <cmd>'` · `docker run --network none` |
| Parallelism and load | `pytest -n auto` · `jest --maxWorkers=100%` · `go test -p 8 -race -count=20` · `stress-ng --cpu $(nproc)` beside the run |
| Leaks | `jest --detectOpenHandles` · `vitest --reporter=hanging-process` · goleak `VerifyTestMain` · `python -X dev -W error::ResourceWarning -m pytest` |

A perturbation that fails every time (a zone, a date, network off) is deterministic: one red run
before the fix and one green run after prove it. Otherwise use the bound: detecting a failure rate
p with confidence c needs N = ln(1−c)/ln(1−p) runs: 299 for p = 1% at 95%. A clean run of N
reports `p < 3/N at 95%`; a fix is verified with N from the observed rate (p ≈ 5% → N = 59; never
observed → N = 300). `/flaky-test-hunt` owns the N-run loop.

## Interface conformance, real-engine parity, env parity

- **Interface conformance:** type the double against the real interface (`jest.Mocked<Repo>`, `vi.mocked`, `create_autospec(Repo, spec_set=True)`, `MagicMock(spec=Repo)`, generated mockery or uber-go/mock mocks, Mockito strict stubs, `MockBehavior.Strict`), then rename a method on the real interface: the spec'd double fails, the loose one stays green. The type error or `AttributeError` at the cited line is the proof.
- **Real-engine parity:** run the same test on the fake and on Testcontainers pinned to the production major. The duplicate key, over-length value, FK or `ON CONFLICT` case that passes on the fake and fails on the real engine is the proof; § Data's constraint and concurrency oracles take it from there.
- **Env parity:** run the production path with the test flag off (`NODE_ENV=production`, `TESTING=False`) on the same input; an outcome that differs from the tested path proves a seam no test covers.

## Class variants

### V67. Order dependence and shared state: perturbation (order)

- module-level containers, non-final statics, singletons and caches; spies, `patch().start()` and fake timers not restored; env vars, system properties, default `TZ` and locale, cwd, `sys.path` and logger level mutated without restore; wide `beforeAll` or session fixtures returning mutable objects; a shared database row or sequence
- proof: three or more shuffle seeds, the victim alone vs in the suite, and the polluter → victim pair bisected

### V68. Clock, zone and locale: perturbation (`TZ`, faked date, `LANG`)

- `today()`, `utcnow()`, `new Date()`, DB `NOW()` defaults in fixtures, JWT `exp`, cron, TTLs, ages on 29 February, month and year ends, a fixture date that expires, DST gaps, `toLocaleDateString`, Turkish-i casing: under every boundary zone and instant in § Perturbation

### V69. Randomness, sleeps, leaks, network and shared resources: perturbation, repeat-run bound

- unseeded faker, random or UUID values that are asserted; fixed sleeps used as synchronisation (`setTimeout` promises, `time.sleep`, `waitForTimeout`, `cy.wait(<ms>)`); open handles, timers, goroutines, unclosed files; DNS, OAuth token fetches, SDK default endpoints, telemetry init; fixed ports, fixed temp paths and shared database names under parallel workers; over-tight timing assertions

### V70. Test doubles that lie: interface conformance, real-engine parity

- **Proof**: The double typed or spec'd against the real interface fails where it drifted
- **Proof**: The same test on the production engine (Testcontainers) fails where the fake passed
- the SUT mocked (a `jest.mock` of the test's own module, a `patch` of the function under test, a stubbed spy of the SUT); loose doubles (`MagicMock()` without `spec`, `as any` doubles passed into the SUT, `RETURNS_DEEP_STUBS`, `mockk(relaxed = true)`, Moq loose, `mock.Anything`); mocks of what the project does not own (an ORM builder, an HTTP client's internals) instead of a port; frontend mocks (MSW, `page.route`, fixtures) not typed or validated from the API schema
- an emulated database (SQLite, H2, pg-mem, EF in-memory) for a production Postgres or MySQL; a repository mocked in an "integration" test; transaction-wrapped tests hiding commit-time hooks

### V72. Test seams and special-casing in production: env parity, old test on new code

- **Proof**: The production path with the test flag off behaves differently from the path the tests exercise
- **Proof**: The base version of an edited test fails against the head source where the edited test passes: the oracle was moved to fit the code
- `if (process.env.NODE_ENV === 'test')`, `settings.TESTING`, `@VisibleForTesting` members called from production code, test helpers imported by shipped modules; an input literal from a test compared in production code; `__eq__` / `equals` / `[Symbol.toPrimitive]` returning a constant

### V73. UI, end-to-end and property-based tests: break the SUT, markup mutation, injected violation

- three UI breaks (remove the element, change its text, delay the render past the timeout); five markup mutations for selectors (class rename, sibling reorder, wrapper added, text moved, attribute dropped); an overlay over a `force: true` click
- six injected accessibility violations on the stories or pages the a11y gate claims; three visual deltas and 20 of 20 stable re-renders
- three seeded codec mutants for a round-trip property, with the shrunk counterexample pinned as an `@example` or a regression file
