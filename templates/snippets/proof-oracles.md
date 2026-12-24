# Proof oracles: how to prove each class of defect

An **oracle** is a pass or fail signal no person has to judge. Every class of defect has one, a test that fails first because of
it, and a list of variants the fix must survive. This page holds the rules for all of them and says which file to open. Used by
[`refute-before-report.md`](refute-before-report.md) gate 6 and by every fix command. Security payloads:
[`exploit-payloads.md`](exploit-payloads.md).

**Open the one file your class is in** (table at the end), and read only the class you need. The table gives number ranges: grep one
number (`V474`) in the `proof-oracles/` folder, not here.

## Failing first, then green

1. Drive the **real entry point**: the route, the job handler, the resolver, the built page, the pipeline.
2. Run the test **before** the fix. It must fail on the oracle's assertion, not on setup. Paste the failing line into the finding.
3. Apply the fix; the same test goes green; then run every variant of the class and the control.
4. A test that passes before the fix proves nothing. The candidate goes back to the verifier: the claim or the test is wrong.
5. Keep the test, one file per finding, named after its class (`orders-list.query-count.spec.ts`).

Reuse the harness the repo already has before writing one. No harness at all: run a scripted probe, paste its output as it is
and label it `Probe (recorded)`, never `Test`. The finding stays Unconfirmed until a test exists.

## A fix passes the whole class

A fix tested on the one reported place is a fix for that place. The regression test runs **every** variant the project can meet,
and the **control** (the same entry point on its normal path, or the case a precedent exempts) stays exactly as it was.

## Scope of use (read first)

- **Never the production primary, a shared target or a live account** without the user's explicit go. Use a local, CI or restored
  copy, a scratch container, `${TMPDIR}` and the run folder. `EXPLAIN ANALYZE` runs the statement: wrap one that changes data in
  `BEGIN; … ROLLBACK;`. Copy production data only when anonymised.
- **An audit writes nothing into the audited repo.** Print `find -newer <stamp>` on its root at the end: it must be empty. Read
  git with `GIT_OPTIONAL_LOCKS=0`.
- **Installed tools only**, never `npx -y` or a global install, with telemetry off (`CI=true DO_NOT_TRACK=1`) and at the version
  the lockfile pins. A proof that depends on a default names the version it read.
- **A tool that did not run is `NOT-RUN` or `blocked`, never PASS.** So is one that matched nothing.
- **Count effects where they land** (rows, provider calls, messages), never log lines or how often a handler was called.
- **Mock at the edge** (the network, the provider client), never the code under test.
- **Limits and budgets come from the configuration the code reads**, so the test proves the wiring.
- **No tricks:** no special case for the test's input, no detecting the harness, no cache kept between runs.

A claim about cost (faster, smaller latency) also needs [`proof-oracles/timing.md`](proof-oracles/timing.md).

## Which file

"§ Data" or "§ Backend" in another file means that area's rows here; "V210" means the row whose range holds it. A V-number is never
reused or renumbered. A proof cited by name ("Lighthouse median"): `grep -l '^## Lighthouse median' proof-oracles/*.md`.

| Area | Classes | What | File |
|---|---|---|---|
| **Data** | V1–V4 | reads (N+1, indexes, unbounded reads, paging) | [data-reads](proof-oracles/data-reads.md) |
|  | V5–V10 | writes (lost update, uniqueness, transactions, deadlock) | [data-writes](proof-oracles/data-writes.md) |
|  | V11–V15, V20, V21, V23, V24 | schema and migrations (locks, compatibility, rollback, constraints, retention) | [data-schema](proof-oracles/data-schema.md) |
|  | V16–V19, V22 | tenants and values (isolation, soft delete, money, time, connections) | [data-values-and-tenants](proof-oracles/data-values-and-tenants.md) |
| **Performance** | V25–V28, V34 | calls that wait or block | [performance-async](proof-oracles/performance-async.md) |
|  | V29–V33, V35 | memory, buffering and growth | [performance-memory](proof-oracles/performance-memory.md) |
|  | V36–V42 | more than one replica | [performance-replicas](proof-oracles/performance-replicas.md) |
|  | V43–V47 | queues and overload | [performance-overload](proof-oracles/performance-overload.md) |
| **Frontend** | V48, V150, V151 | bytes shipped | [frontend-bytes](proof-oracles/frontend-bytes.md) |
|  | V49, V50, V147–V149 | loading a page (LCP, layout shift, blocking) | [frontend-load](proof-oracles/frontend-load.md) |
|  | V51–V53 | using a page (INP, re-renders, memory) | [frontend-runtime](proof-oracles/frontend-runtime.md) |
| **Testing** | V54–V60, V66, V71 | tests that cannot fail | [testing-assertions](proof-oracles/testing-assertions.md) |
|  | V61–V65 | tests that never run or never turn CI red | [testing-execution](proof-oracles/testing-execution.md) |
|  | V67–V70, V72, V73 | flaky tests and doubles that lie | [testing-flakes-and-doubles](proof-oracles/testing-flakes-and-doubles.md) |
| **Code quality** | V74–V79 | failures the code hides | [code-errors](proof-oracles/code-errors.md) |
|  | V80–V86 | types, logic, copies and metrics | [code-types-and-logic](proof-oracles/code-types-and-logic.md) |
| **Accessibility and UI states** | V87, V89–V93, V95, V96, V99, V100, V104 | accessibility, keyboard, focus and announcements | [a11y-interaction](proof-oracles/a11y-interaction.md) |
|  | V88, V94, V97, V98, V101–V103 | accessibility, names, ARIA, contrast, size and reflow | [a11y-names-and-layout](proof-oracles/a11y-names-and-layout.md) |
|  | V105, V106, V109, V110 | UI states | [ui-states](proof-oracles/ui-states.md) |
|  | V108, V113, V118, V119 | client rendering (cleanup, memory, reactivity) | [render](proof-oracles/render.md) |
|  | V107, V114–V117 | server rendering | [ssr](proof-oracles/ssr.md) |
|  | V120–V124 | client data | [client-data](proof-oracles/client-data.md) |
|  | V125–V131 | routing | [routing](proof-oracles/routing.md) |
|  | V111, V112, V132–V140 | i18n and RTL | [i18n](proof-oracles/i18n.md) |
|  | V141–V144 | design tokens, motion and charts | [design-tokens-motion-charts](proof-oracles/design-tokens-motion-charts.md) |
|  | V145, V146 | render measurement (floating surfaces, control rows) | [render-measurement](proof-oracles/render-measurement.md) |
| **Mobile** | V152–V158 | lifecycle, permissions, links and push | [mobile-lifecycle](proof-oracles/mobile-lifecycle.md) |
|  | V159, V172–V174 | offline writes and identity | [mobile-offline](proof-oracles/mobile-offline.md) |
|  | V160, V164–V167 | mobile accessibility | [mobile-a11y](proof-oracles/mobile-a11y.md) |
|  | V161, V162, V168–V171 | mobile performance | [mobile-performance](proof-oracles/mobile-performance.md) |
|  | V163, V175–V179 | platform conventions, store rules, native bridge, app size | [mobile-platform-and-store](proof-oracles/mobile-platform-and-store.md) |
| **SEO** | V180–V188 | technical SEO | [seo](proof-oracles/seo.md) |
| **Observability** | V189–V193, V202 | logs and error tracking | [logs-and-errors](proof-oracles/logs-and-errors.md) |
|  | V194–V197 | traces | [traces](proof-oracles/traces.md) |
|  | V198–V201, V208 | metrics, probes and the pipeline | [metrics-and-pipeline](proof-oracles/metrics-and-pipeline.md) |
|  | V203–V207 | alerts and SLOs | [alerts-and-slos](proof-oracles/alerts-and-slos.md) |
| **DevOps** | V209–V216 | CI gates | [ci-gates](proof-oracles/ci-gates.md) |
|  | V217–V219 | CI caches, affected runs and speed | [ci-caches-and-speed](proof-oracles/ci-caches-and-speed.md) |
|  | V220–V226, V242 | releases | [release](proof-oracles/release.md) |
|  | V227–V230, V232, V290 | migrations, deploys, canaries | [deploy](proof-oracles/deploy.md) |
|  | V231, V233, V234 | shutdown, flags and declared config | [shutdown-flags-config](proof-oracles/shutdown-flags-config.md) |
|  | V235–V241, V243 | images and compose | [images-and-compose](proof-oracles/images-and-compose.md) |
| **Infrastructure** | V244–V248 | Terraform | [terraform](proof-oracles/terraform.md) |
|  | V249–V254 | deletion safety and backups | [backups-and-deletion](proof-oracles/backups-and-deletion.md) |
|  | V255–V261 | serverless and cost ceilings | [serverless-and-cost](proof-oracles/serverless-and-cost.md) |
|  | V262–V267 | Kubernetes rendering and pod templates | [k8s-render](proof-oracles/k8s-render.md) |
|  | V268–V273 | Kubernetes availability and rollout | [k8s-availability](proof-oracles/k8s-availability.md) |
|  | V274–V281 | Kubernetes wiring and API versions | [k8s-wiring-and-versions](proof-oracles/k8s-wiring-and-versions.md) |
|  | V282–V287 | the edge proxy | [edge](proof-oracles/edge.md) |
|  | V288, V289 | DNS, TLS and network | [dns-tls-network](proof-oracles/dns-tls-network.md) |
| **Distributed** | V291–V299 | queues and topics | [messaging](proof-oracles/messaging.md) |
|  | V300–V303, V323–V327 | dual writes, outbox and event contracts | [dual-write-and-events](proof-oracles/dual-write-and-events.md) |
|  | V304–V309 | retries and deadlines | [retries-and-deadlines](proof-oracles/retries-and-deadlines.md) |
|  | V310–V319 | locks, leaders, clocks and schedules | [locks-and-clocks](proof-oracles/locks-and-clocks.md) |
|  | V320–V322 | durable workflows and sagas | [workflows](proof-oracles/workflows.md) |
| **Backend** | V328–V333, V336–V338 | status codes, methods and the published spec | [http-contract](proof-oracles/http-contract.md) |
|  | V334, V335 | idempotency keys and paging | [idempotency-and-paging](proof-oracles/idempotency-and-paging.md) |
|  | V340–V346 | validation and edge errors | [validation-and-edge-errors](proof-oracles/validation-and-edge-errors.md) |
|  | V339, V347–V349 | numbers, money and time on the wire | [wire-format](proof-oracles/wire-format.md) |
|  | V350–V357 | jobs, states and outbound calls | [jobs-and-state](proof-oracles/jobs-and-state.md) |
| **Migration** | V358–V362, V366, V367, V369 | routes, guards, rules and shapes | [migration-surface](proof-oracles/migration-surface.md) |
|  | V363–V365, V368, V370–V373 | values, transactions, side effects and schedules | [migration-values-and-effects](proof-oracles/migration-values-and-effects.md) |
|  | V374–V388 | moving the data and the traffic | [migration-cutover](proof-oracles/migration-cutover.md) |
| **Align** | V389, V390, V395, V398, V399, V406 | the convention and its rules | [align-oracle](proof-oracles/align-oracle.md) |
|  | V391–V394, V396, V397, V407, V408 | the sweep and value swaps | [align-sweep](proof-oracles/align-sweep.md) |
|  | V400–V405 | imports, props, names, copies and layers | [align-swaps](proof-oracles/align-swaps.md) |
| **Product** | V409–V412 | routes, links and dead controls | [product-surface](proof-oracles/product-surface.md) |
|  | V413–V421 | tracking plan and plan facts | [product-tracking-and-plans](proof-oracles/product-tracking-and-plans.md) |
|  | V422–V429 | launch readiness and criteria | [product-launch](proof-oracles/product-launch.md) |
| **Documentation** | V433–V439, V446 | claims against the code | [docs-claims](proof-oracles/docs-claims.md) |
|  | V430–V432, V440–V445, V447–V449 | links, samples and structure | [docs-structure-and-samples](proof-oracles/docs-structure-and-samples.md) |
| **Business** | V450–V456, V477 | prices, billing and money rules | [pricing-and-billing](proof-oracles/pricing-and-billing.md) |
|  | V457–V462, V480 | tax and invoices | [tax-and-invoices](proof-oracles/tax-and-invoices.md) |
|  | V463–V473, V479, V481 | ledger, records and reports | [ledger-and-reports](proof-oracles/ledger-and-reports.md) |
|  | V474–V476, V478, V482–V484 | lifecycles and cycle pairs | [lifecycle-and-cycles](proof-oracles/lifecycle-and-cycles.md) |
| **Learning** | V490–V498 | facts and references | [learning](proof-oracles/learning.md) |
|  | V499–V509 | memory, decisions and load budget | [learning-memory-and-adrs](proof-oracles/learning-memory-and-adrs.md) |
| **AI engineering** | V510–V525 | the LLM trust boundary | [llm-trust](proof-oracles/llm-trust.md) |
|  | V526–V539 | gateway, prompts, evals and retrieval | [llm-engineering](proof-oracles/llm-engineering.md) |
| **Data engineering** | V540–V552, V563, V564 | loads and derived data | [data-loads](proof-oracles/data-loads.md) |
|  | V553–V562, V565–V569 | data tests, contracts, extracts and copies | [data-tests-and-extracts](proof-oracles/data-tests-and-extracts.md) |
| **Algorithms** | V590–V598 | growth, recursion and loops | [complexity](proof-oracles/complexity.md) |
|  | V599–V604 | search, sort, keys and randomness | [algorithm-contracts](proof-oracles/algorithm-contracts.md) |
|  | V605–V609 | geometry and numbers | [geometry-and-numbers](proof-oracles/geometry-and-numbers.md) |
| **FinOps** | V570–V577 | budgets and cost tags | [guardrails-and-allocation](proof-oracles/guardrails-and-allocation.md) |
|  | V578–V582 | paid calls and polling | [spend-paths](proof-oracles/spend-paths.md) |
|  | V583–V589 | storage, egress and money figures | [storage-egress-pricing](proof-oracles/storage-egress-pricing.md) |
