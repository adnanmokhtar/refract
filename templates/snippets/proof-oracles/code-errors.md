# Proof oracles: code quality, failures the code hides

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Feed one concrete input to the real entry point and show the wrong outcome. A maintainability claim runs one command on the merge-base and on the head and prints both numbers. Probe on a scratch branch; prove the restore with `git diff --exit-code`. Settled questions: [`../precedents/code-quality.md`](../precedents/code-quality.md).

## Oracles

- **Port fault injection** (V74–V76, V78): The dependency at its port throws, rejects, times out, answers an error status or returns a partial result; the caller-visible outcome (status, typed error, rethrow with cause, retry scheduled, nothing published, error state shown) is wrong before the fix and right after

## Port fault injection

**Fails first when:** the failure is injected and the caller still sees success: a 200, an empty
list, a `null`, a sent confirmation, a spinner that never stops.

| Stack | Shape |
|---|---|
| Jest / Vitest | `vi.spyOn(gateway, 'charge').mockRejectedValueOnce(new Error('boom'))` (Jest: `jest.spyOn`); call the route through `supertest` or `fastify.inject`; assert the documented error status, the logger or tracker spy called once with the error, nothing published |
| pytest | `mocker.patch.object(svc.gateway, "charge", side_effect=ProviderError("boom"))`; `with pytest.raises(BillingError) as ei: …`; assert `ei.value.__cause__` is the provider error |
| Go | a fake implementing the port that returns `errBoom`; `if !errors.Is(err, errBoom) { t.Fatalf(…) }` |
| JUnit | `when(gateway.charge(any())).thenThrow(new IOException("boom"))`; `assertThrows(BillingException.class, …)`; AssertJ `hasCauseInstanceOf(IOException.class)` |
| RSpec | `allow(gateway).to receive(:charge).and_raise(Net::ReadTimeout)`; `expect { … }.to raise_error(BillingError)` |
| PHPUnit | `$gateway->method('charge')->willThrowException(new RuntimeException('boom'))`; `$this->expectException(BillingException::class)` |
| .NET | Moq `.ThrowsAsync(new HttpRequestException("boom"))`; `await Assert.ThrowsAsync<BillingException>(…)`; assert `InnerException` |
| HTTP dependency | a local stub (msw, nock, `httptest.NewServer`, WireMock, respx) answering `500` with a JSON body, a non-JSON body, and a hang past the client timeout. An unchecked status (`fetch` does not throw on 4xx / 5xx) is proven by the `500` with a valid-looking JSON body |

Inject each dependency on the path in turn, and once **inside cleanup** (a `finally`, a `close`).
The control: the same entry point with no failure injected returns its normal result.

## Unhandled-failure hook

Turn the silent failure into a red test, then assert the caller observes it. On Node an unhandled rejection exits 1 by default and under `NODE_OPTIONS=--unhandled-rejections=strict`,
and a registered `process.on('unhandledRejection')` handler keeps the process alive: read the
error-handling pre-flight's context lines before trusting the default.

```bash
NODE_OPTIONS=--unhandled-rejections=strict npx jest test/orders/refund.spec.ts   # an unhandled rejection kills the process
npx vitest run test/orders/refund.spec.ts                                       # Vitest reports unhandled rejections as errors
PYTHONASYNCIODEBUG=1 pytest -W error::RuntimeWarning -W error::pytest.PytestUnraisableExceptionWarning tests/test_refund.py
```

.NET: a test fixture that subscribes `TaskScheduler.UnobservedTaskException` and fails the test.
Ordering: hold the dependency on a deferred promise, call, assert the caller has **not** reported
completion, resolve, assert it has (`expect(done).toBe(false)` → resolve → `true`).

## Cause chain

`expect(err.cause).toBe(original)` · `assert exc.__cause__ is original` · `errors.Is(err, ErrNotFound)` ·
`assertThat(e).hasCause(original)` · `Assert.Same(original, ex.InnerException)` · Rust
`err.source()` downcast. Interrupt: run the call in a thread, interrupt it, assert
`Thread.currentThread().isInterrupted()` afterwards. Finally override: the body throws and the
`finally` returns: assert the throw is observed. Status mapping: a table test where each documented
error reaches its documented status (validation 400 / 422, unauthenticated 401, forbidden 403,
missing 404, conflict 409, upstream 502 / 503).

## Paired-state restore

After the injected failure: a second `acquire` of the lock succeeds within a short timeout (Go
`mu.TryLock()` is true); the hook's busy flag is false (`renderHook` + `act`, then
`expect(result.current.pending).toBe(false)`); `close` was called exactly once (a spy, `verify(…)`);
a file written through a fake whose `Close` returns an error makes the function return that error;
Python runs under `python -X dev -W error::ResourceWarning`. Handle counts that grow with load are
the performance pack's socket-and-handle-count oracle (§ Performance).

## Class variants

### V74. Swallowed or dropped error: port fault injection

- an empty or comment-only handler; a handler that only logs; a handler that never reads the error; `.catch(() => {})`; Go `if err != nil {}`; Python `except: pass`, `except Exception: continue`; Ruby `rescue nil`
- each dependency on the path fails in turn: throw, reject, timeout, error status, partial result (2 of 3 batch items), and a failure inside cleanup
- pass: the documented status or typed error reaches the caller, logged once (not swallowed, not twice), state rolled back or compensated

### V75. Failure turned into a success value: port fault injection

- `catch → return [] / null / {} / false / 0`; `.catch(() => setData([]))`; a 2xx or `{ ok: true }` after a caught failure; Go `if err != nil { return nil }`; Python `except …: return None`
- pass: the caller can tell failure from empty (a typed error, an error state, a `Result` / discriminated union), and a declared degrade mode is visible (log with context or metric)

### V76. Unchecked failure signal: port fault injection

- an HTTP body parsed with no status check (`fetch`, `requests`, `httpx`, `net/http`): the stub answers `500` with a JSON body, a `404`, a non-JSON body
- Go errors assigned to `_`; Rust `let _ =` / `.ok();` on a `Result`; `subprocess.run` without `check=True`; a Node callback whose `err` is never read; a Java boolean result (`File.delete()`) ignored
- pass: each signal turns into the documented failure

### V77. Unobserved async failure: unhandled-failure hook

- **Proof**: The runner set to fail on an unobserved failure (an unhandled rejection, a never-awaited coroutine, an unobserved task) fails before the fix and passes after; ordering is observable with a deferred dependency
- a promise neither awaited, returned nor caught; `forEach(async …)`; `.map(async …)` not collected; an async callback to an emitter or timer; `new Promise(async …)`; a `.then` chain with no rejection handler
- Python `create_task` with no reference kept, a coroutine never awaited; C# `async void`; Kotlin `GlobalScope.launch`
- the dependency rejects; resolves after the caller returned; rejects after a timeout; the action is invoked twice; it is aborted mid-flight
- pass: the hook stays quiet and the caller observes the rejection and the completion order

### V78. Catch-all, lost cause, rewritten outcome: cause chain

- **Proof**: The original failure is reachable from what surfaces (`cause`, `__cause__`, `errors.Is`, `getCause()`, `InnerException`, `source()`), the interrupt flag survives, a `finally` does not replace the throw
- a bare `except`, `except BaseException`, `catch (Throwable | Exception)`, `rescue Exception` around business logic: inject a programmer error and an interrupt / cancellation and assert both leave the handler
- a new error thrown in a handler without the original as `cause`; Python `raise X` without `from`; Go `%v` where callers use `errors.Is`; an error compared by its message text
- `return` / `throw` in `finally`; `InterruptedException` swallowed; a validation error mapped to 500
- pass: the cause chain, the interrupt flag, the original throw and the documented status all survive

### V79. Paired state not restored on the error path: paired-state restore

- **Proof**: After an injected failure every paired resource or flag is back at baseline: the lock is free, the busy flag false, `close` called exactly once, handles at their starting count
- a lock, semaphore or mutex acquired with no `finally` / `defer` / `with` release; a busy, pending or in-flight flag set before an await and cleared only on success; a counter incremented and decremented around a call; a file opened for writing outside `with` / try-with-resources / `using`, and its `Close` error dropped
- failure at each await between acquire and release, plus cancellation and timeout
- pass: every paired value is back at baseline after each failure, and a written file's close error is returned
