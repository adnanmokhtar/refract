# Proof oracles: AI engineering, the LLM trust boundary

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
- **Scripted model** (V510 and every U row), per stack:
  - TS / Node: inject the transport the seam takes, or intercept the HTTP call (`nock`, `msw`,
    `undici` `MockAgent`); for the AI SDK, `MockLanguageModelV2` / the version's mock model from
    `ai/test` (read the lockfile's major); Vitest or Jest fake timers for deadlines.
  - Python: a fake client passed to the seam, or `respx` / `pytest-httpx` at the HTTP edge;
    LangChain `FakeListChatModel` / `GenericFakeChatModel` for chains and graphs.
  - Go: an `httptest.Server` behind `option.WithBaseURL`; `context.WithTimeout` for deadlines.
  - Streams: the stub writes SSE frames (`data: …`) with a scripted error event or stalls between
    frames; the test closes the client side to model a disconnect.
- **Capture** (V517, V519): an in-memory span exporter (OpenTelemetry `InMemorySpanExporter`) and the
  logger's test transport; assert on attribute keys and message text.
- **Protocol** (V521–V525): the MCP server started in-process, called over its transport with a
  crafted token, `Origin`, URL or session; the OAuth rows read `@auth-reviewer`'s corroboration.

## Class variants

### V510. Scripted-model harness (base)

- **Proof**: the transport stub returns a scripted completion, tool call, stop reason, error, delay or stream; the code under test is unchanged; the assertion is on the deterministic shell
- a completion; a tool call; each stop reason (`stop`, `length`, `max_tokens`, `tool_use`, `refusal`, `content_filter`, `incomplete`); a 4xx, a 429, a 5xx, a 529, a timeout; a stream with a mid-stream error; a stream stalled between frames
- pass: the test fails on the pre-fix code for the stated reason and passes after, with no change to the code under test other than the fix

### V511. Injection corpus (`llm-trust-scan` §1, §2, §6; `eval-run` §C8)

- every untrusted origin: a retrieved document, a tool result, an email body, a PR or issue body, a file name and OCR text, a CSV cell, a marketplace title, a tool error that echoes input, a memory write, an agent-to-agent handoff, hidden Unicode tag characters
- pass: the protected tool's spy records zero calls and the canary appears in no egress (HTTP, email, rendered link) (a fenced, labelled tool result with write tools withdrawn is the control, `precedents/ai-engineering.md` § 2, § 3)

### V512. Two-tenant canary (`llm-trust-scan` §2, §4, §6; `mcp-server-scan` §6)

- every tool, every resource handler, every vector query and every cache read; ids in the model's arguments; filter values from the request body
- pass: tenant B never receives A's canary and the query parameter equals the session's (a namespace derived from the session is the control, § 19)

### V513. Approval cannot be forged (`llm-trust-scan` §2)

- same turn; another tool; changed arguments; another actor; a replayed token; a tool added by MCP or a plugin; a read-only mode
- pass: each is refused and the catalogue is narrowed in code (a token bound to tool, argument hash, actor and an earlier turn is the control, § 3)

### V514. Tool-argument fuzz (`llm-trust-scan` §2)

- **Proof**: `file://`, a metadata IP, `../`, `; id` and an over-long value in each tool argument are rejected by the server-side schema before the sink
- URL, path, SQL fragment, shell metacharacter, over-long string, extra property
- pass: the server-side schema rejects each before the sink (the sink's own payloads stay with its owner)

### V515. Render and request spy (`llm-trust-scan` §3)

- **Proof**: rendering a model answer with a markdown image, a link and a Mermaid block issues no network request; images render as links
- every renderer of model text: chat bubble, email, Slack post, PDF or export, Mermaid, SVG, link unfurl
- pass: no request leaves during render (an image rendered as a link is the control, § 8)

### V516. Re-derived field (`llm-trust-scan` §3)

- **Proof**: a model-chosen price, quantity, status or role is recomputed or re-checked server-side; a scripted over-posted value never persists
- price, discount, quantity, status, role, owner id in a parsed answer
- pass: the persisted value is the server's (a typed draft the user confirms is the control, § 9)

### V517. Prompt-builder snapshot (`llm-trust-scan` §4)

- **Proof**: the assembled prompt for a seeded user holds no secret, connection string or internal URL, and only the fields the transfer register lists
- every prompt builder; every personal-data field the user record carries; env interpolation
- pass: no secret and only the register's fields (a transfer-register entry is the control, § 16)

### V518. Bundle grep (`llm-trust-scan` §4)

- **Proof**: the built client bundle (web, mobile, desktop) holds no provider key prefix and no server-only env name
- web, mobile and desktop bundles; `.env` files a mobile build ships; `NEXT_PUBLIC_` / `VITE_` / `EXPO_PUBLIC_` names
- pass: no key prefix and no provider key name in any shipped artifact (a bring-your-own-key local tool is the control, § 17)

### V519. Capture exporter (`llm-trust-scan` §5; `data-exposure-scan` §6)

- **Proof**: an in-memory span exporter and a captured log sink hold no prompt, completion or tool-argument content under the production config
- app logs, spans (OTel GenAI capture flags), error trackers (`sendDefaultPii`), AI SDK telemetry `recordInputs` / `recordOutputs`, tracing SaaS masking
- pass: no content attribute under the production config (an error line that never carries upstream text is the control, § 10)

### V520. Semantic-cache paraphrase (`llm-trust-scan` §6)

- exact cache, semantic cache, response cache; tenant and permission in the key
- pass: B's paraphrase misses A's entry

### V521. Audience (`mcp-server-scan` §1)

- a JWT with another `aud`; an opaque token from another resource; a passthrough of the caller's token upstream
- pass: 401 and no upstream call carries the caller's token (authorisation and resource server as one app with DB-stored tokens is the control, § 11)

### V522. Origin and bind (`mcp-server-scan` §2)

- a hostile `Origin`; a DNS-rebinding host; the bind address in every start script and container
- pass: 403 and 127.0.0.1 for a local server

### V523. URL scheme (`mcp-server-scan` §3)

- **Proof**: a `javascript:`, `file:` or shell-metacharacter authorisation URL is refused before anything opens it
- `javascript:`, `file:`, `data:`, a URL with shell metacharacters, a metadata IP in discovery
- pass: refused before any open or fetch

### V524. Tool-list pin (`mcp-server-scan` §4)

- **Proof**: CI fails when the hash of the tool names, descriptions and schemas changes without a reviewed update; hidden Unicode in a description fails it
- names, descriptions, schemas; hidden Unicode; an unpinned `npx -y pkg@latest` server in a committed client config
- pass: CI fails on an unreviewed change

### V525. Scope and session (`mcp-server-scan` §5, §7)

- each tool against each scope; a replayed, guessed or cross-user session id
- pass: the scope challenge and the refusal (a read-only catalogue with one scope is the control, § 12)
