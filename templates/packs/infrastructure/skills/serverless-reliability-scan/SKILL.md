---
name: serverless-reliability-scan
description: "Finds functions that run twice, lose messages or flood the database: queue visibility, dead letters, partial batches, concurrency, retries, timeouts. Lambda, SQS, Cloud Run, Pub/Sub, Azure Functions, Cloudflare. Not other workers (messaging-scan)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# serverless-reliability-scan

Joins **each function to what triggers it and to what it calls**, and judges the pair. A finding needs both **deployed**, a slow, failing or busy moment that happens, and nothing that absorbs it: an idempotency key the handler enforces, `batch_size = 1`, reserved concurrency under the limit. **Both values of the pair are cited**, or the provider's default named as a default.

## Run it

`bash scripts/serverless-reliability-scan.sh <root>` from this skill's folder. With an offline plan (`iac-lifecycle-scan`, "Plan lane") in `$SCAN/plan.json` it also prints the joins. The number that opens a group is the class.

Without Bash, or few functions: **write one line per function**: trigger, function timeout, queue visibility, batch size and window, partial-batch switch, dead-letter path with its retention, concurrency ceiling, retries, what it calls and that thing's limit. Write the default into an empty cell. Then ask every class of every line, and open every handler.

## Classes

- **§1 The caller gives up first**, SLS-01 (high when the work has side effects): API Gateway waits 29 s by default and an Azure HTTP trigger is cut at 230 s, while the function may run longer. Safe: async invoke; a 202 with the work queued; a raised quota on a Regional API.
- **§2 The queue hands it out again**, SLS-02 (high on money, mail and other side effects): visibility below 6 × (function timeout + batching window) (`THR-QUEUE-VISIBILITY`); the platform accepts anything from 1×. The same for a Pub/Sub ack deadline, a Service Bus lock, an ECS or Kubernetes worker's longest job. Safe: the handler extends it, or drops a repeat by message id.
- **§3 Nowhere for failures to go**, SLS-03 (high): a queue with no redrive policy; an async function, stream or Pub/Sub push with no dead-letter target; a Cloudflare consumer with none (dropped after 3 tries); a dead-letter queue that keeps messages **no longer than** its source; `maxReceiveCount` of 1 or 2. A DLQ on a function that SQS polls does nothing: it belongs on the queue.
- **§4 One bad record repeats the batch**, SLS-04 (medium; high with side effects): a batch over 1 without `ReportBatchItemFailures`, **or with it while the handler throws or returns nothing**: the switch needs the code. Cloudflare: messages not acked one by one.
- **§5 More copies than the downstream can take**, SLS-05 (high): ceiling × connections (or calls) per instance above the database's or partner's limit. No ceiling written is the platform's (`THR-SCALE-CEILING`). `reserved_concurrent_executions = 0` on a production function: it never runs. Pool arithmetic: database `connection-config-scan` when installed.
- **§6 Retries that multiply**, SLS-06 (high): a Kinesis or DynamoDB stream with no `maximum_retry_attempts` (the default is for ever), no bisect and no failure destination: one record stops the shard. Client × gateway × SDK × async × queue on work that is not idempotent: multiply them out.
- **§7 Warm capacity nobody needs**, SLS-08 (medium): provisioned concurrency or minimum instances with no latency goal. Instances × hours, never money.
- **§8 Memory extremes**, SLS-09 (low, and only with a profile).
- **§9 Other platforms' shape**, SLS-10 (medium): Cloud Run with request concurrency 1 and no reason, or a 3600 s timeout behind retries; an Azure HTTP function meant to run past 230 s; Flex or a Cloudflare consumer with no maximum in front of a database.

One step down on a deployed non-production stack; Hardening on preview stacks.

## Proof

Shapes: [`serverless-and-cost.md`](../../../../snippets/proof-oracles/serverless-and-cost.md) V255 to V259, V261; [`edge.md`](../../../../snippets/proof-oracles/edge.md) V282. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 16 to § 24, § 51, § 52, § 62.

- §2, §3, §5: the join row before and none after, or a `terraform test` assertion that fails first. §4: a unit test with one bad record in a batch returns only that id.
- A setting that names a platform limit cites the vendor's page and its date.
- **Never deploy** (`sam`, `serverless`, `wrangler`, `pulumi up`), never load cloud credentials; CDK and SAM stop at `synth` and `validate`. A live read needs a profile the user confirmed, else `NO-DATA(<profile>)`. The poison-record test runs only on a sandbox the user names.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: log retention and the ceiling's bill `iac-cost-scan` §3, §8; hops in front of the gateway `edge-reliability-scan` §1; workers that are not serverless distributed-systems `messaging-scan` when installed; KEDA floors `k8s-availability-scan` §4; queue and table deletion `iac-lifecycle-scan` §7; roles and public URLs security `iac-scan`; alarms observability `alert-rule-lint`.

## Output

```
<file:line>  high  §2 SLS-02  <function, env>: visibility <n> s (<file:line>) under 6 × <n> s, <effect>. Fix: <value>. Proof: <join | trace | test | unconfirmed: step>
§1 none · §2 1 found · … · not run: <why>
```

No functions: `N/A (no function surface)`. All nine classes get a state.
