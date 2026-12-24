# Precedents: AI engineering (LLM calls, budgets, loops, metering, models, evals, retrieval, trust)

The verifier opens this for an AI candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § AI engineering. A match clears the candidate unless the **Flips** evidence is shown with a `file:line`, a lockfile version or a dated provider page.
Numbers are stable.

**Trust-boundary rows are security's** (injection, tool authority, secrets to a provider, tenant scope of retrieval, MCP), judged under [`finding-verification.md`](../finding-verification.md); § 1 to 20 and § 29 are its calibration. Without that pack they are listed, never cleared.

## The claim, restated

> Under **[a provider error, timeout, truncation, refusal, disconnect, looping tool, retired model]**, **[the route, job or turn]** reaches **[the call at file:line]** without
> **[a budget, loop cap, settle rule, stop-reason branch, schema check, live model id, eval gate]**, which costs **[tokens, a charge for nothing, a 400 each time, a cut answer saved]**.

A model id, parameter rule or SDK default is never stated from memory: use `model-lifecycle.tsv`, the lockfile, or a page fetched this run.

## Trust boundary

1. **The user's own text in the user role** is the design. Flips: documents, mail or others' rows placed there as theirs. 2. **Tool results encoded in a labelled fence.** Flips: a payload can close it, or a write tool stays callable after the read.
3. **Write tools withdrawn after a read of outside text, and a confirmation bound to tool, arguments and person in an earlier turn.** Flips: the flag is optional, the model sees the token, or arguments are not compared.
4. **Ids checked against the session inside `execute`.** Flips: one tool does not. 5. **A tool list filtered in code.** Flips: only the prompt restricts it, or a read-only mode still declares a write tool. 6. **Staff-written templates.** Flips: a tenant or import can write them.
7. **A tenant's own names in its own prompt.** Flips: text from third parties or another tenant. 8. **Images shown as links, `react-markdown` without `rehype-raw`.** Flips: any renderer loads images.
9. **Output coerced into a draft the user confirms.** Flips: a field sets price, quantity, status or access unchecked. 10. **A request deadline that aborts the call.** Flips: a worker or stream outlives it, or an error logs the prompt.
11. **One app as MCP authorisation and resource server.** Flips: it forwards the caller's token, or takes JWTs with no audience check. 12. **A read-only MCP list asserted at boot.** Flips: a write tool registered on a condition, or scope not checked per tool.
13. **`/v1/messages` on an SMS client.** Flips: with `max_tokens`. 14. **A debit keyed by turn under a unique index.** Flips: a key per attempt. 15. **`cohere` in "coherence", `agent` in "user agent"** are noise.
16. **Personal data with a transfer record.** Flips: another provider or category. 17. **`dangerouslyAllowBrowser` with the user's own key.** Flips: the operator's key. 18. **An extractable prompt with no secret.** Flips: it is the only access rule.
19. **A namespace from the session.** Flips: from the body or the model. 20. **A knowledge base seeded by migration.** Flips: anything writes at run time. 29. **A guardrail plus gates** is fine; the classifier alone is the fault.

## Engineering

21. **A moving alias with a scheduled eval and alert.** Flips: the eval misses that feature. 22. **No output cap where a gateway caps.** Flips: its config was not read. 23. **Retries on cheap repeatable calls.** Flips: it generates, charges, sends.
24. **AI SDK `generateText` with no `stopWhen` runs one step.** Flips: a condition with no step bound, or another major. 25. **A prefix under the cache minimum** has nothing to fix. 26. **Snapshots of recorded answers.** Flips: of live output.
27. **No temperature on Claude 4.7 or later and OpenAI reasoning models** is required (others return 400). Flips: an older model on a single-answer task. 28. **A retired id in a changelog or test.** Flips: in code, env, a fallback list.
30. **A documented bounded leak** counts only when the bound is true: concurrency × replicas, not "one batch".

## Real shapes

- A provider may be reached by raw HTTP with no SDK: take the inventory first, not a name search. Read what each billed feature charges on, across the product: one may charge on success and another before the call.
- An answer cut by length and recorded as whole is the fault. Tests that stub the transport are plumbing, not an eval.

## Posting

No money, outage, wrong answer or unmeasured change: Hardening. One client's defaults are one finding. Whether a failed turn is charged, and the eval bar, are decisions: name them. Never ask the model whether it is right.

## Do not dismiss with

"The SDK has a timeout" (600 s × 3 against a 30 s route?) · "it always returns valid JSON" (the stop-reason branch?) · "the agent stops when done" (the cap?) · "we have AI tests" (of the stub, or real outputs?).
