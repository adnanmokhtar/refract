# Proof oracles: FinOps, paid calls and polling

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A missing guardrail is proved from files; money spent only from the user's billing export. **Assert a quantity, a shape or a sum, never a price from memory**: a `$` appears only in V589. Family **P** is a plan or render, **L** a lint, **S** a stub or fake timer, **E** an emulator or scratch read-back, **R** a reconciliation, **T** a documented console-only control. A **T** proof alone is Hardening or Unconfirmed, never a Finding.

- No cloud credentials: unset the `AWS_*`, `GOOGLE_*`, `AZURE_*` and `DIGITALOCEAN_*` variables; `KUBECONFIG` points at an empty scratch file; Terraform plans with fake credentials and `-refresh=false`.
- Limits, caps, schedules and tag keys are read from the files the system reads.
- Containers start with `--rm`, a name the run owns and a port on 127.0.0.1; the report says they were removed.

Settled questions: [`../precedents/finops.md`](../precedents/finops.md).

## Harnesses

- **The plan** (V570, V571, V575, V583, V584, V582's IaC half): reuse the offline `plan.json` that
  infrastructure `iac-cost-scan` left under `$SCAN` when that pack ran; otherwise `terraform init
  -backend=false`, fake credentials, `terraform plan -refresh=false -out="$OUT/p"`, `terraform show -json`.
  `guardrail-scan`'s `guard.jq` and `allocation-scan`'s `tags.jq` are the assertions: the fix's re-check is
  the same `jq` on the patched plan, and the row disappears. A repo with Terraform 1.6+ keeps the proof as
  a `.tftest.hcl` with `command = plan` and `assert` blocks over the same values.
- **Stubs and fake timers** (V578–V582, V587): the project's own HTTP client or SDK wrapper pointed at a
  local stub (`nock`, `msw`, `respx`, `responses`, an `httptest.Server`, WireMock) that counts calls and can
  answer the provider's cap error; Jest/Vitest `useFakeTimers`, `freezegun`/`time-machine`, Go's injected
  clock; the replica count read from the prod render, never typed in.
- **Emulators** (V582–V585): MinIO (`mc ilm rule ls`) or LocalStack (`awslocal s3api
  get-bucket-lifecycle-configuration`, `awslocal sqs receive-message`) for the object store and queue; a
  scratch database of the project's engine with its migrations applied for the retention job. DigitalOcean
  Spaces' lifecycle supports Expiration and AbortIncompleteMultipartUpload and nothing else: a transition rule is not a fix there.

## Class variants

### V578. Cap stub (`spend-path-scan` §1)

- **Proof**: the org or month budget read set at its cap through the project's own budget store: the next request through every entry point (route, job, consumer) makes **zero** calls to the stub provider and emits one alert event; below the cap the call goes through
- every paid dependency (LLM, SMS, WhatsApp/Graph, maps, e-mail, geocoding); every entry point that reaches it (route, job, consumer, cron); the cap read before the call, not after; a call made through a second client that bypasses the wrapper; a retry path after the cap
- pass: zero provider calls at the cap from every entry point and one alert event; per-tenant credit metering alone fails (§ 16); a provider-side hard cap read back clears to Hardening (§ 15)

### V579. Unit counter scrape (`spend-path-scan` §2)

- **Proof**: N calls to the stub (successes and the failures the provider bills) leave the counter at N, labelled with dependency, tenant and feature, read from the registry scrape or the captured log
- a successful call; a provider-billed failure (a 4xx the provider charges, a partial stream); a call from a background job with no request context; a second client instance
- pass: the counter equals N with dependency, tenant and feature labels; a provider dashboard exported and cited is the control

### V580. Provider cap read-back (`spend-path-scan` §3)

- **Proof**: the runbook or ADR names the provider's spend limit, its value and the read-back step (`T`); a stub answering the provider's cap error (Anthropic 429 `enforced_spend_limit_reached`, OpenAI `project_spend_limit_exceeded`) receives exactly one call and no retry, and the error surfaces as an alert
- the cap error at the first call, mid-stream and in a batch job; the generic retry wrapper around the client; a workspace or user limit answering a different status than the org cap
- pass: the limit, its value and its read-back are written down (`T`, never more than Hardening from files); the cap error is surfaced once and never retried

### V581. Fake-timer call budget (`spend-path-scan` §4, §6)

- **Proof**: with fake timers, one simulated hour (and one day) of the scheduler × the prod replica count from the render makes ≤ the declared number of calls to the billed fake; with the webhook configured, the poll makes none; a busy loop around the billed call is bounded by its delay
- every scheduler style in the stack (`@Cron`/`@Interval`, `setInterval`, `node-cron`, BullMQ `every` / `upsertJobScheduler`, Celery beat, APScheduler, `@Scheduled(fixedRate)`, `robfig/cron`, a CronJob `schedule`, a KEDA `pollingInterval` on a billed scaler) × the prod replica count × calls per run; a `while (true)` / `for {}` around a billed call with no delay; the webhook configured and not configured
- pass: ≤ the declared budget; a schedule against a flat-rate store prints contention (§ 1); an outbox relay or lease renewal (§ 17) and a blocking long-poll inside the loop (§ 18) are the controls

### V582. Long-poll assertion (`spend-path-scan` §5)

- **Proof**: a mocked queue client records `WaitTimeSeconds ≥ 1` on every receive; Terraform `receive_wait_time_seconds ≥ 1` in the plan; an empty LocalStack queue costs ≤ 60 ÷ wait receives per consumer per minute
- a receive with no `WaitTimeSeconds`; with 0; a queue whose Terraform `receive_wait_time_seconds` is absent (default 0) while the client omits it; boto3, AWS SDK v3, Go and Java clients; `sqs-consumer` options
- pass: every receive waits ≥ 1 s; a busy queue with a documented sub-second latency need is the control
