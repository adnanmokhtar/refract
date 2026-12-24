# Proof oracles: infrastructure, serverless and cost ceilings

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **T** is a tool on files, **P** the offline plan JSON, **K** a scratch kind cluster, **H** the edge harness, **L** live and read-only, **S** a static trace with both ends, defaults included.

- Copies under `$SCAN`, offline plans and scratch clusters only. No `apply`, `destroy`, `import`, `state mv/rm`, install or patch anywhere else, ever.
- Every `kubectl`, `helm` and `kind` call carries `KUBECONFIG="$SCAN/kind.kubeconfig"`; an unset one is refused, and `~/.kube/config` is never read.
- Terraform: `init -backend=false` on a copy, fake credentials, `plan -refresh=false`, `mock_provider`. Never run `gixy --fix`, `helm dependency update` or `checkov --download-external-modules` in the project tree.
- Read the versions first (Terraform, Kubernetes minor, Helm major, controller tag). Version not read: Unconfirmed, with the probe written out.
- Count objects, not exit codes: a tool that read fewer objects than were rendered is NOT-RUN for the rest. A live target the user did not confirm is `NO-DATA(<target>)`.

Settled questions: [`../precedents/infrastructure.md`](../precedents/infrastructure.md).

## Cost candidates (no V of their own)

COST-01…07, 09–13 and N4 are candidates, not findings. Their proof is the plan value (P) plus the
quantity expression `quantity × unit (price key) = per-hour or per-month expression`, written out
under the `/cost-audit` arithmetic halts. A `$` appears only with a cited bill line or a dated
pricing page; finops prices the candidates when installed. Log retention (V260) and scale ceilings
(V261) have class oracles because their failure is a behaviour, not a price.

## Class variants

### V255. Queue timing (IV-5): the `VIS` row of `plan-joins.jq` (`serverless-reliability-scan` §2)

- Lambda + SQS standard and FIFO; a batching window added; Lambda Managed Instances (90 min, precedents § 24); ECS or Kubernetes workers polling SQS (visibility vs the worst-case job); SNS → SQS → Lambda; EventBridge Pipes; Cloud Run + Pub/Sub push (ack deadline); Azure Functions + Service Bus (lock duration)
- pass: `plan-joins.jq` prints no `VIS` row: every `visibility ≥ 6 × (timeout + batching window)` per `THR-QUEUE-VISIBILITY` (AWS itself rejects only below 1×)

### V256. DLQ path (IV-6): plan join (`serverless-reliability-scan` §3)

- SQS redrive with DLQ retention > source retention; Lambda async destination / DLQ (precedents § 19 for SQS-polled functions); stream event-source `destination_config` + `maximum_retry_attempts` (default -1, forever) + `bisect_batch_on_function_error`; EventBridge target DLQ; SNS subscription redrive; Step Functions `Catch`; Pub/Sub `dead_letter_policy`; Service Bus `max_delivery_count`
- pass: every source in the plan has a dead-letter path whose retention outlives the source's

### V257. Partial batch: one-bad-record unit test (`serverless-reliability-scan` §4)

- `function_response_types` missing `ReportBatchItemFailures`; set while the handler never returns `batchItemFailures` on some catch path; CDK `SqsEventSource({ reportBatchItemFailures })`; SAM `FunctionResponseTypes`; Serverless Framework `functionResponseType`
- pass: a unit test with one failing record in a batch of N returns exactly that record's id, and the other N-1 are not redelivered

### V258. Concurrency ceiling and cold-start cost: plan + arithmetic (`serverless-reliability-scan` §5, §7–§9)

- **Proof**: The plan value of reserved / maximum concurrency × per-instance connections ≤ the downstream's limit; `reserved = 0` flagged separately
- SLS-05 reserved or ESM maximum concurrency unbounded toward a finite downstream (DB `max_connections`, a rate-limited API); `reserved_concurrent_executions = 0` disables the function (a separate finding); SLS-08 provisioned concurrency or min instances on a non-latency path; SLS-09 memory at the extremes (low); SLS-10 Cloud Run / Functions / Azure Functions max instances, concurrency and timeout shape
- pass: `max concurrency × connections per instance ≤ downstream limit`, written out with both values cited; a cold-start control names its latency requirement

### V259. Retry storm: one poison record (`serverless-reliability-scan` §6)

- stream sources with `maximum_retry_attempts = -1`; no `maximum_record_age_in_seconds`; no bisect; SDK retries × platform retries × queue redelivery multiplying; async invoke retries on a non-idempotent handler
- pass: one bad record injected on a sandbox stack is retried a bounded number of times, lands in the dead-letter path, and `IteratorAge` recovers (L on a sandbox the user names, else the static product of retry counts)

### V260. Log retention (IV-8): plan vs HCL (`iac-cost-scan` §3)

- **Proof**: Plan JSON `retention_in_days`, read against the HCL (they disagree on unset, precedents § 52)
- explicit log groups with `retention_in_days` unset (0 = never expire, so a plan-based check passes, precedents § 52); Lambda auto-created `/aws/lambda/*`; API Gateway execution and access logs; VPC flow logs; RDS `enabled_cloudwatch_logs_exports`; ECS `awslogs-create-group`; GCP log bucket `retention_days`; Azure Log Analytics `retention_in_days`; proxy access logs with health and static paths not excluded (E6)
- self-hosted Loki / Prometheus retention is observability's; audit-log retention too short for compliance is security's
- pass: every log sink in the plan has a finite retention, and each auto-created group is declared in IaC with one

### V261. Scale ceilings (IV-9): quantity arithmetic (`iac-cost-scan`; `serverless-reliability-scan` §5)

- ASG max; ECS service autoscaling max; Lambda reserved + ESM maximum concurrency; Cloud Run max instances (default 100); DynamoDB autoscaling max and static `PROVISIONED`; Aurora Serverless v2 `max_capacity`; Azure `app_scale_limit`; HPA `maxReplicas` and KEDA `maxReplicaCount` × requests vs the namespace quota (K-HPA-COST)
- pass: every autoscaler has a max (`THR-SCALE-CEILING`), and `max × unit` is written out against the quota; a capacity increase is the user's decision
