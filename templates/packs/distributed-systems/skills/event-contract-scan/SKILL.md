---
name: event-contract-scan
description: "Use when asked to check event schemas, message payloads, an event store or projections, or why a consumer broke after a deploy: breaking changes, strict readers, changed meaning, version conflicts, replays."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: event-contract-scan

An event outlives the code that wrote it: it waits in a topic, a dead-letter queue or an event store while each side deploys alone. Find the
change, the reader or the store write that breaks on that. Read-only: never touch a registry, broker or store that is not a scratch container.

## Run it

`bash <this skill's folder>/scripts/event-contract-scan.sh [root ...]` from the repository root. `CONTRACT_BASE=<directory that mirrors the
repository's paths>` gives the old contracts; else it takes the merge-base with `BASE_BRANCH`. .NET, JVM or Python code: also `scripts/event-contract-stacks.sh`.
A tool line says `PASS`, `BREAKING`, `NOT-RUN` or `blocked`. A tool that parsed nothing is never a pass. `NOT-RUN` for a class means it was not looked at.

Without Bash, or on about 40 files or fewer: read every schema, event type, producer, consumer, event store and projection whole. With an old copy
or a git base, compare each schema **and each producer** with its old version line by line.

## For each event, answer

1. Who reads it: here, in another repository, and in a replay of old events? Which side deploys first?
2. Did a field go, change type, become required or take a used number? Did its **meaning** change with the same name?
3. What does the reader do with an extra field, a new enum value, a new type, a broken body?
4. For a store: which version did the decision read, and does the append carry it?
5. For a projection: what does the same event do the second time?

A hit is a finding when another process, a later release or a replay reads the thing. An HTTP body, a config schema and a type used inside one process are not
events. A strict schema on what this service **sends** is fine. Look for the control elsewhere: a registry mode, a contract test in CI, an upcaster, a later migration.

## The classes

**§1 A breaking change** (high; BLOCKER when a live reader uses the field). A field removed, renamed or retyped, a new required field, a protobuf number used again, an
enum value old readers have no default for, a schema deleted while somebody reads it, a registry that checks only the last version of a
topic kept for years. Tool gaps: json-schema-diff ignores `enum`, `pattern` and `format`; the AsyncAPI diff does not judge payloads.
Safe: a new optional field with a default, a new number and `reserved`, a new event version sent beside the old one.

**§2 A message used without checking it** (medium; high when a bad one blocks the queue or is saved). `JSON.parse` or `json.loads` straight into the work on a topic that has a schema. Safe:
parse with the schema, and park what fails.

**§3 A reader that breaks on something new** (high when the producer deploys alone). `assertNever` or a throw in `default`, `.strict()`, `extra="forbid"`, a hand-made Jackson
`ObjectMapper`, an Avro enum with no default. Safe: ignore the unknown field, log and ack or park the unknown type.

**§4 Same field, new meaning** (high). The unit, scale, rounding or time zone changes, `null` now means unknown, a status covers more. Every tool passes this. In the
producer's diff look for a new factor or rounding on a sent field, then at each reader's own arithmetic on it. With no old version, compare the producer with the schema's description and with the readers.

**§5 Names and versions** (medium; high for a stored event nobody can read). Two spellings of one topic, a producer nobody hears, a consumer nobody feeds, a type copied by hand into another service with
different fields, no version in the envelope, no upcaster for an old shape, no event id set by the producer.

**§6 An append with no expected version** (high). The code reads the stream, decides, then appends with the default "any" or an explicit `ANY`: two deciders both win. Safe: pass the version that was
read and decide again on a conflict. An audit stream with no rule may use `ANY`.

**§7 An event table with no unique stream and version** (high). Search the migrations and the ORM model, and any later migration that adds the index.

**§8 A projection that counts twice** (high when somebody acts on the number). `x = x + 1`, or an insert with no conflict rule, with the checkpoint saved separately, before or after. Safe: both in one transaction, or a write
guarded by position or event id. A rebuild into a new table and a swap is fine.

**§9 Replay does something** (high). An `apply`, `when` or `evolve` that sends, calls, reads the clock or makes an id; a snapshot with no schema version, or loaded without the events after it.

**§10 A screen that reads too early** (medium). A command, then a redirect to a list fed by a projection. Safe: return the position and wait for it, or read the write side.

## Not graded here

HTTP API drift: backend `http-contract-scan`. A body cast to a type with no check: code-quality `type-safety-scan` (report it here when that pack is not installed). A message that keeps failing: `messaging-scan` §3.
A cursor that skips events: `dual-write-scan` §6. Order by time across streams: `coordination-scan` §9. Open workflow runs: `workflow-scan` §2. A stock or balance decision: also security. List them as routed.

## Prove it

§1: the format's own tool, old against new, both directions. §2, §3: the real handler with a broken body, an extra field and an unknown type: parked or acked, no throw. §4: old and new events through the current
reader give the same amount. §6, §7: two deciders released together: one wins. §8: throw between the write and the checkpoint, start again, deliver twice: same number. §9: replay the
whole stream with the outside port counted: zero calls. §10: pause the projection. Recipes: search `V323` to `V327` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). Two cited lines, the
removed field and the reader that uses it, are proof for §1. Otherwise *unconfirmed* with the test named. Format facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md); known
false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

Turning the compatibility check off is not a fix.

## Output

One line per finding, then one line per class, all ten:

```
src/stock/publisher.ts:12 [report-with-fix] high §4: quantity now counts boxes (was pieces); shop/consumer.ts:20 still reads pieces, so the shop shows too little stock.
  Fix: a new field quantityBoxes, the old one unchanged. Proof: V324, fails today.
Class coverage: §1 checked (4 schemas, 1 finding; buf blocked) · §6 N/A (no event store) · §10 not run (<why>)
```

`[report-with-fix]`: the change, the reader and the effect are shown. `[report-flagged]`: one link is unproven, and the line names it. A high finding is confirmed by a reader who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
