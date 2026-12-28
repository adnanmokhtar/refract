# Proof oracles: backend, jobs, states and outbound calls

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **U** is a request or job through the real bootstrap, **T** a tool exit, **S** a static fact with both ends, **L** a non-production base URL named in `--live`.

- Versions come from the lockfile; none read, `Unconfirmed (version UNREAD)`.
- Database-dependent rows run on the production engine in a container. No writes to shared data, no load.
- Assert on the response body as text, never on the object the handler returned.

Settled questions: [`../precedents/backend.md`](../precedents/backend.md).

## Real-bootstrap harness

Build the app from the project's own module and the configure function `main.ts` calls, on the adapter it uses, against a scratch
database. A test that makes its own `new ValidationPipe()`, `Fastify()` or filter proves nothing about what ships. Nest on Fastify
also needs `getHttpAdapter().getInstance().ready()`; Spring needs `@SpringBootTest`, not a `@WebMvcTest` slice; Go the real router constructor.

- **Jobs and schedules** (V351–V353): the processor class the module registers, on the real queue in a container (an eager or
  in-process queue proves nothing); fire times from the scheduler library's own iterator (`cron`'s `sendAt`, APScheduler
  `get_next_fire_time`, Quartz `getFireTimeAfter`, robfig `Next`); for overlap a 1 s schedule running a 2.5 s job for 6 s with a
  concurrency counter; fake timers for misfire windows.
- **Cross-commit replay** (V351): `git worktree add $SCRATCH/prev <base>`; enqueue with the old producer, consume with the new
  processor, then the reverse.

## Property shapes (backend)

A property is **shown to fail on the pre-fix code first**. Engines: fast-check `fc.commands` + `fc.asyncModelRun`, Hypothesis `RuleBasedStateMachine`, jqwik `ActionChain`.

| Shape | Closes | Property |
|---|---|---|
| **S4** (state × event) model | V350 | command sequences over {create, pay, ship, cancel, refund, …} against a transition-table model → `(ok, state)` matches the model after every step; terminal states accept nothing; effect counts match |

## Class variants

### V350. Illegal events and terminal states: state × event (`state-transition-scan` §1–§2; a transition persisted without a status predicate → § Data V5)

- every (state × event) pair, entered via HTTP, job, webhook, admin action and a replayed provider event; terminal states × every event; wildcard sources and events with no `from:`
- refusals the library swallows: `ignore_invalid_triggers=True`, `allow_event_without_transition=True`, AASM `whiny_transitions: false`, an XState `actor.send` with no `can()`, a looplab/fsm error dropped, a Spring Statemachine `sendEvent` result ignored
- pass: an illegal pair yields a typed error (409/422) and **zero** side effects (effects counted, not the state); terminal states never change (property S4; UI statecharts and handlers that check the result are the control, B-R5)

### V351. Job payloads across time and deploys: job payload replay (`job-lifecycle-scan` §1–§3)

- a model object or entity in the payload, pickle, a Quartz `JobDataMap` entity; update, or a relation changed, after enqueue; delete and soft-delete after enqueue (ActiveJob without `discard_on ActiveJob::DeserializationError`, Laravel `SerializesModels` without `$deleteWhenMissingModels`, an id-based `findOneOrFail` with no not-found branch); old → new and new → old consumer, scheduled, delayed and retried jobs included
- pass: the job acts on current data (or a documented snapshot), discards a missing record once with a log line and 0 retries, and both consumer directions succeed (cross-commit replay; drained-by-runbook queues and versioned payloads are the control, B-R7)

### V352. Schedules: fire times and overlap (`job-lifecycle-scan` §4–§6; once-per-fleet → V40; the DST-day count of a coordinated schedule → V319)

- a run longer than the period on one process: npm `cron` without `waitForCompletion`, node-cron without `noOverlap`, Laravel without `withoutOverlapping`, Spring `fixedRate` on virtual threads, Quartz without `@DisallowConcurrentExecution`, robfig without `SkipIfStillRunning`; after a restart
- `@nestjs/schedule` (source of 6.1.3 and 12.0.2, on `cron` 4.4.0): `@Cron` overlaps unless `waitForCompletion: true` is passed; `@Interval` is a plain `setInterval` and overlaps an async body; every scheduled method is wrapped in a log-only try/catch, so a throw neither stops the schedule nor surfaces
- downtime across 1 and N fire times on a must-run job (billing, settlement, payout, month-end) with no misfire instruction, grace or coalesce (APScheduler's default grace is 1 s)
- a schedule with no `timeZone` / `zone=` / `->timezone(` / `spec.timeZone`; an hour field 0–3 in a DST zone; month-end (`L`, the 31st)
- pass: max concurrency 1 on one process; executions after downtime equal the documented misfire policy; exactly one run per business day at the intended local time (idempotent, read-only, cheap jobs are the control, B-R8)

### V353. Job result or failure discarded: job failure recorded (`job-lifecycle-scan` §7; retry classification and partial effects → V304, V308)

- a BullMQ `Worker` with no `failed` listener and `attempts` ≤ 1 or `removeOnFail: true`; Celery `ignore_result=True` with a later `AsyncResult`; Spring `@Async` `void` business methods; FastAPI `BackgroundTasks` on a money path (they raise after the 200); Laravel money jobs with no `failed()`
- pass: making the job throw leaves an observable failure record (a failed-jobs row, a DLQ entry, a counter an alert reads)

### V354. Outbound response handling: body closed, status mapped (`http-contract-scan` §12; `edge-error-scan` §8; status unchecked → V76; shape trusted → V80)

- Go `resp.Body` never closed or drained (golangci `bodyclose`); Python `stream=True` outside `with`; a provider 401/404/429 passed through as our status (`res.status(err.response.status)`, `HTTPException(status_code=e.status_code)`)
- pass: the FD count stays stable at 2 × pool + 1 calls; a provider error becomes our own 502/503/424 with our code (a documented proxy or BFF is the control)

### V355. POST redirected to GET: POST redirect (`http-contract-scan` §12; retries and per-attempt keys → V307; a redirect to an internal host → security `ssrf-scan` §4)

- 301/302/303/307/308 on an outbound POST through `fetch`/axios/`requests` with default redirect settings to a configurable base URL
- pass: a POST is never silently turned into a GET that "succeeds"; 307/308 keep the method and body or the redirect is refused

### V356. Multipart order and partial uploads: multipart order and abort (`http-contract-scan` §13; caps → security `file-access-scan` §2; temp-file cleanup → V79)

- file-first and file-last part order (busboy/multer `fileFilter` or `destination` reading `req.body`, `@fastify/multipart` `request.parts()` loops reading a field after a file); abort at 1 %, 50 %, 99 %; streaming to object storage with no byte-count check; `CompleteMultipartUpload` in a `finally`
- pass: the same outcome for either part order; no object and no row after an abort

### V357. The version pair rule: every framework-trap row (HC §11 and the lane rows of VB, EE, WF and JL)

- for each framework trap, the two most recent majors where behaviour differs (Express 4/5, Nest 11/12, Fastify 4/5, pydantic 1/2, Jackson 2/3, Rails 7.1/7.2, axum 0.7/0.8, Apollo 4/5, Spring Boot 3/4)
- pass: the oracle is run on the installed version, and the finding states that version; a row whose version is `UNREAD` is Unconfirmed
