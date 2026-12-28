---
name: event-contract-scan
description: "Finds event schemas, readers, event stores and projections that break on a deploy or a replay: removed fields, strict readers, changed meaning, version conflicts. For a consumer that broke after a release. Not HTTP APIs (http-contract-scan)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# event-contract-scan

An event outlives the code that wrote it: it waits in a topic, a dead-letter queue or an event store while each side deploys alone. Read-only: never touch a registry, broker or store that is not a scratch container.

A finding needs another process, a later release or a replay that reads the thing, and no control elsewhere: a registry mode, a contract test in CI, an upcaster, a later migration. An HTTP body, a config schema and a type used inside one process are not events. A strict schema on what this service **sends** is fine.

## Run it

`bash <this skill's folder>/scripts/event-contract-scan.sh [root ...]` from the repository root. `CONTRACT_BASE=<directory that mirrors the repository's paths>` gives the old contracts; else it takes the merge-base with `BASE_BRANCH`. .NET, JVM or Python code: also `scripts/event-contract-stacks.sh`. A tool line says `PASS`, `BREAKING`, `NOT-RUN` or `blocked`. A tool that parsed nothing is never a pass.

Without Bash, or on about 40 files or fewer: read every schema, event type, producer, consumer, event store and projection whole. With an old copy or a git base, compare each schema **and each producer** with its old version line by line.

**For each event, answer:** who reads it, here, in another repository and in a replay, and which side deploys first? Did its **meaning** change with the same name? For a store: which version did the decision read, and does the append carry it? For a projection: what does the same event do the second time?

## Classes

- **§1 A breaking change** (high; BLOCKER when a live reader uses the field): removed, renamed, retyped, newly required, a protobuf number used again, an enum value old readers have no default for, a schema deleted while somebody reads it, a registry that checks only the last version of a topic kept for years. Tool gaps: json-schema-diff ignores `enum`, `pattern` and `format`; the AsyncAPI diff does not judge payloads. Safe: a new optional field with a default, a new number and `reserved`, a new event version sent beside the old one.
- **§2 A message used without checking it** (medium; high when a bad one blocks the queue or is saved): `JSON.parse` or `json.loads` straight into the work on a topic that has a schema.
- **§3 A reader that breaks on something new** (high when the producer deploys alone): `assertNever` or a throw in `default`, `.strict()`, `extra="forbid"`, a hand-made Jackson `ObjectMapper`, an Avro enum with no default. Safe: ignore the unknown field, log and ack or park the unknown type.
- **§4 Same field, new meaning** (high): unit, scale, rounding or time zone, `null` now means unknown, a status covers more. Every tool passes this. In the producer's diff look for a new factor or rounding on a sent field, then at each reader's own arithmetic on it. With no old version, compare the producer with the schema's description and with the readers.
- **§5 Names and versions** (medium; high for a stored event nobody can read): two spellings of one topic, a producer nobody hears, a consumer nobody feeds, a type copied by hand into another service with different fields, no version in the envelope, no upcaster for an old shape, no event id set by the producer.
- **§6 An append with no expected version** (high): the code reads the stream, decides, then appends with the default "any": two deciders both win. An audit stream with no rule may use `ANY`.
- **§7 An event table with no unique stream and version** (high). Search the migrations, the ORM model, and any later migration that adds the index.
- **§8 A projection that counts twice** (high when somebody acts on the number): `x = x + 1`, or an insert with no conflict rule, with the checkpoint saved separately. Safe: both in one transaction, or a write guarded by position or event id; a rebuild into a new table and a swap.
- **§9 Replay does something** (high): an `apply`, `when` or `evolve` that sends, calls, reads the clock or makes an id; a snapshot with no schema version, or loaded without the events after it.
- **§10 A screen that reads too early** (medium): a command, then a redirect to a list fed by a projection. Safe: return the position and wait for it, or read the write side.

**Routed:** HTTP API drift backend `http-contract-scan`; a body cast to a type with no check code-quality `type-safety-scan` (report it here when that pack is not installed); a message that keeps failing `messaging-scan` §3; a cursor that skips events `dual-write-scan` §6; order by time across streams `coordination-scan` §9; open workflow runs `workflow-scan` §2; a stock or balance decision, also security.

## Proof

A recipe per class: search `V323` to `V327` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). §1 needs the format's own tool in **both** directions; §4 passes every tool, so put old and new events through the current reader and compare the amount; §9 replays the whole stream with the outside port counted: zero calls. Two cited lines, the removed field and the reader that uses it, are proof for §1. Otherwise *unconfirmed* with the test named. Format facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md); known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

Turning the compatibility check off is not a fix.

## Output

One line per finding, then one line per class, all ten:

```
src/stock/publisher.ts:12 [report-with-fix] high §4: quantity now counts boxes (was pieces); shop/consumer.ts:20 still reads pieces, so the shop shows too little stock.
  Fix: a new field quantityBoxes, the old one unchanged. Proof: V324, fails today.
Class coverage: §1 checked (4 schemas, 1 finding; buf blocked) · §6 N/A (no event store) · §10 not run (<why>)
```

`[report-flagged]` instead, when one link is unproven: name it. A high finding is confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, a second pass and `self-verified`.
