---
description: "Counts what a running system shows on the live sources the user names: stuck sagas, dead-letter depth, missing undos, doubled effects, unknown event versions. Read-only. The runtime lane of /ds-audit, which reads the code."
kind: command
pack: distributed-systems
allowed-tools: [Read, Write, Grep, Glob, Bash, Task]
---

# /audit-distributed-tx --live=<source=target,…>

It reads no code: `/ds-audit` does, and `/ds-audit --runtime` runs this page. A count is evidence, not the cause.

## Safety

- **Only the targets `--live` names:** `redis=<url>`, `rabbitmq=<mgmt-url>`, `kafka=<bootstrap>`, `sqs=<profile>@<region>`, `nats=<url>`, `temporal=<address>`, `db=<read-only DSN>`, with credentials from the user's environment. Everything else is `NO-DATA(<source>)`.
- **No default context or profile.** The first line of every block that may run a cluster or cloud tool is the one below. A cloud tool runs only with the named profile, after `aws sts get-caller-identity --profile <p>` was printed. No profile: stop that source.
- **Read-only.** No send, delete, purge, ack, redrive, claim, undo or signal. The only file written is the report.

## The five counts

1. **Stuck runs:** older than the flow's declared limit, grouped by the step they wait on. Some rightly wait days for a person. No limit declared: print `threshold undeclared`, no verdict.
2. **Dead letters:** depth, oldest, growing or not, per queue; for BullMQ the failed set.
3. **Undo gaps:** failed runs whose finished steps were not all undone.
4. **Doubled effects:** one business id with two mails, refunds or stock moves.
5. **Unknown event versions:** versions no handler declares.

```bash
SCAN=$(mktemp -d "${TMPDIR:-/tmp}/dtx.XXXXXX"); export KUBECONFIG="$SCAN/empty-kubeconfig"; : > "$KUBECONFIG"   # first line, always
kafka-consumer-groups.sh --bootstrap-server "$KAFKA" --describe --group "$GROUP"
rabbitmqctl list_queues name type messages_unacknowledged consumers arguments
aws sts get-caller-identity --profile "$PROFILE"
aws sqs get-queue-attributes --profile "$PROFILE" --region "$REGION" --queue-url "$DLQ_URL" --attribute-names All
nats consumer info "$STREAM" "$CONSUMER"
redis-cli -u "$REDIS" XPENDING "$STREAM" "$GROUP"; redis-cli -u "$REDIS" XINFO GROUPS "$STREAM"
temporal workflow show -w "$WORKFLOW_ID" --output json   # check the flags of the installed version
```

- BullMQ: `queue.getJobCounts('failed', 'waiting', 'delayed')` from a read-only script, never the app's process.
- An engine: its own list of running executions older than the limit; print the command. A home-made one: a read-only query on its state table. Choreography with no such table: `NO-DATA(choreography: no ledger)`.
- The flows and their limits: `ai/patterns/saga-*.md`, `ai/patterns/event-handlers.md`.

## Who explains a count

Skip a count that is zero or `NO-DATA`.

| Count | Goes to |
|---|---|
| Stuck runs sharing a step | `@workflow-orchestrator`, with the table |
| Dead letters | `messaging-scan` § 3; replay with `dlq-replay`, after the fix ships |
| Undo gaps | `workflow-scan` § 4 to § 6 |
| Doubled effects | `messaging-scan` § 2, `dual-write-scan` § 4; money or stock: security `logic-race-scan` § 4 |
| Unknown versions | `@event-sourcing-architect`; `event-contract-scan` § 1 |

An undo by hand is a person's work, written in `ai/runbooks/saga-recovery.md`.

## Output

Written to `ai/audits/<YYYY-MM-DD>-distributed-runtime.md`; under `/ds-audit --runtime`, a block in that report. Every number names the command it came from.

```
## /audit-distributed-tx complete (runtime lane)
Sources: <name=target | NO-DATA(<source>)>, one per line
Stuck runs: <n | NO-DATA>          | flow | run | since | waits on | limit | → |
Dead letters: <sum | NO-DATA>      | queue | depth | oldest | trend | → |
Undo gaps: <n | NO-DATA>           | run | failed at | undone | missing | → |
Doubled effects: <n | NO-DATA>     | handler | business id | effects | → |
Unknown versions: <n | NO-DATA>    | type | version | count in 24 h | → |
DLQ replay: not run (a write lane | dlq-replay absent)
Verdict: GREEN | YELLOW | RED | NO-DATA        (runtime only; the code verdict is /ds-audit's)
```

Then **`## What to do next`**, one numbered list ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): must fix (doubled effects, undo gaps), should fix (growing dead letters, stuck runs), optional. Each has the count and its source, the `/ds-audit` section that finds the cause, and the check: this page run again on the same targets. Nothing found: one line, "nothing wrong at runtime on <sources>; the code was not audited, run `/ds-audit`".
