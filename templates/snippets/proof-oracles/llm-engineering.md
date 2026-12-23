# Proof oracles: AI engineering, gateway, prompts, evals and retrieval

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Assert on the code **around** the model. Never ask a model whether the code is right, and never count a guardrail library as a gate. Family **S** is a static fact with both ends, **T** a tool exit, **U** a scripted-model test (V510), **L** a live eval on a non-production key, only on the user's word.

- Replace the provider at its transport (`nock`, `msw`, `respx`, a fake client). The seam, the loop, the meter and the parser run for real.
- A model id, retirement date or parameter rule comes from `model-lifecycle.tsv`, the lockfile, or a provider page read in this run. A STALE table makes V532 `blocked`.
- Eval tools write under `$RUN/eval/` with telemetry off (`PROMPTFOO_DISABLE_TELEMETRY=1`, `DEEPEVAL_TELEMETRY_OPT_OUT=1`, `RAGAS_DO_NOT_TRACK=true`). Snyk Agent Scan sends tool descriptions out: never without consent.
- Ledger rows and balances are compared exactly.

Settled questions: [`../precedents/ai-engineering.md`](../precedents/ai-engineering.md).

## Harnesses

- **Inventory** (every row): `python3 -I -B .claude/skills/llm-gateway-audit/scripts/llm-sites.py .
  --out="$RUN/inv" --models --evals` (exit 0 ran, 2 blocked, 4 `--strict` gate); `--self-test` covers
  each lane's seed and decoy. The fix's re-check is the same command on the patched tree: the
  candidate row's column changes (a timeout, a stop-reason read, a model id) or disappears.
- **Counters and ledgers** (V527, V528, V529): count stub invocations per logical request; read the
  ledger and balance rows from the project's real persistence on a scratch database.
- **Models** (V532, V533): `llm-sites.py --models --strict --today=<release date>`; a recorded request
  per configured id through the real request builder, compared with the parameter contract the run
  read from the provider page (dated).
- **Evals** (V536, V537): the project's harness in a scratch branch with a planted failing case; the
  CI job run locally where the platform allows (`act` for GitHub Actions is NOT-RUN unless named).
- **Retrieval** (V539): the project's retriever over the labelled set, filter on and off, on a
  non-production index.

## Class variants

### V526. Loop cap and context trim (`llm-gateway-audit` §L1, §B2)

- **Proof**: an always-tool-call stub stops at the configured cap with a recorded terminal reason; a conversation of twice the window takes the trim path, never a 400 or a silent truncation
- every loop entry point: agent, sub-agent, handoff, background job; caps on model turns, tool calls and wall clock; framework defaults by lockfile version
- pass: the run stops at the cap with a terminal reason; the overlong conversation is trimmed (a one-step `generateText` is the control, § 24)

### V527. Upstream-call counter (`llm-gateway-audit` §B1)

- **Proof**: under a permanent 500 and a permanent timeout, upstream calls per logical request and the wall time stay within the stated budget, counting SDK, app and queue layers
- SDK retries, app retries, framework middleware, queue attempts, all counted together, per entry point
- pass: calls and wall time within the budget (retries on idempotent cheap calls are the control, § 23)

### V528. Metering timeline (`llm-gateway-audit` §M1, §M2, §B5)

- success, provider error, timeout, abort, client disconnect, mid-stream error, refusal, truncation, schema failure, process shutdown; every billed feature in the product under one policy; streaming usage with and without the usage flag; cumulative deltas; cache and reasoning tokens; an unknown model id
- pass: each outcome leaves the ledger the policy states, the provider total is billed, the unknown id raises (a turn-keyed debit with a unique index is the control for double charge, § 14)

### V529. One side effect (`llm-gateway-audit` §L2)

- **Proof**: a tool that succeeds and then has its step fail and re-run produces one email, order or charge
- framework tool retry; agent re-plan; queue redelivery; an approval-gated tool
- pass: one effect, keyed by the tool-call id

### V530. Deadline and disconnect (`llm-gateway-audit` §B1, §B4)

- **Proof**: a stub that sleeps past the caller's deadline is aborted upstream; a client disconnect after one chunk closes the upstream stream
- every streaming route (SSE and WebSocket); route `maxDuration`; proxy read timeout; worker job budget
- pass: the upstream call is aborted (an aggregate request deadline that aborts outbound calls is the control, § 10)

### V531. Fallback and mid-stream error (`llm-gateway-audit` §B3, §B4)

- **Proof**: a 529 on the primary uses the fallback, logs it and passes the same schema, while a 400 is not retried elsewhere; an SSE error after two deltas marks the record failed
- 529, 429, 5xx on the primary; a 400; an SSE `error` after HTTP 200
- pass: fallback used, logged and schema-valid; the 400 surfaces; the record is failed

### V532. Model ids resolve (`prompt-audit` §V1, §V2; `eval-run` §C7)

- code, `.env.example`, IaC (Azure `versionUpgradeOption`, Bedrock ids), YAML configs, eval configs, fallback lists, price tables; aliases; the env value unset and garbage; Evals platform and `v1/prompts` calls
- pass: `llm-sites.py --models --strict` exits 0 and boot fails on a bad id (a retired id in a changelog, migration or 404 test is the control, § 28)

### V533. Parameter contract (`prompt-audit` §V3)

- each configured model id (literal, env default, deployed value); sampling, `thinking`, prefill, forced `tool_choice`, `max_tokens` vs `max_completion_tokens`, `budget_tokens`, a large non-streaming `max_tokens`
- pass: the recorded request matches the dated contract for that id (no temperature on a model that rejects it is the control, § 27)

### V534. Output handling (`prompt-audit` §S1–§S4)

- **Proof**: truncated, refused, incomplete, malformed and over-posted fixtures through the real consumer: handled, never persisted, executed or charged as complete; validation retries bounded
- every consumer of model output (parser, tool executor, persister, biller) for every provider's truncation signal; phrasing drift for a scraped field; an always-invalid answer
- pass: handled, never persisted or charged as complete; retries bounded (field-by-field coercion into a confirmed draft is the control, § 9)

### V535. Strict schema (`prompt-audit` §S5)

- **Proof**: the request carries `strict: true` (or the provider's equivalent) and a schema-violating stub answer is rejected
- every tool and response schema the code relies on
- pass: `strict` sent and a violating answer rejected

### V536. Eval gate fires (`eval-run` §C1, §C2, §C3, §C6; `prompt-audit` §V1)

- **Proof**: a prompt edit on a branch triggers the eval job; a planted failing case turns it red through the tool's own exit map (promptfoo 100)
- the prompt, model and retrieval paths in the CI filter; `|| true`; `continue-on-error`; threshold 0; exit 100 mapped to 0; the merge requirement
- pass: the planted failing case turns the job red (recorded cassettes replayed are the control for EV-3, § 26)

### V537. Judge and leakage (`eval-run` §C4, §C5)

- **Proof**: pairwise judge cases run in both orders with the same verdict; judge agreement on a human-labelled calibration set is stated; dataset × prompt overlap is 0
- judge family vs generator family; order swap; calibration set; judge id pinned; dataset strings in few-shot examples
- pass: verdict stable under swap, agreement stated, overlap 0

### V538. Attribution and seam (`prompt-audit` §P; `llm-gateway-audit` §1)

- log line, cache key, usage row, eval run; every provider import and wire call
- pass: the version is present in all four; no call outside the seam (a one-off script that still carries a budget is the control)

### V539. Retrieval and index (`retrieval-eval` §1–§5; `vector-index-audit` §1–§5)

- filtered and unfiltered recall at k; an unanswerable question; a deleted and a revoked document; an embedding-model change; a metric or dimension change
- pass: recall at target with the filter applied, deleted and revoked content absent, the no-source path taken, the index rebuilt (a namespace per tenant and a migration-seeded read-only knowledge base are the controls, § 19, § 20)
