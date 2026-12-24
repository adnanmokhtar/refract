---
name: tracking-plan-scan
description: "Use when asked to check analytics, product events, conversion pixels or a tracking plan, or whether a launch can be measured: events the plan does not know or nobody fires, one event under two names, missing properties, a purchase counted before it is paid, events sent twice. Segment, GA4, PostHog, Meta and others."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: tracking-plan-scan

Nothing fails when an event is wrong: the build is green and the dashboard is false.

A candidate is a finding when the event fires for real users, there is something to **compare it with** (a plan, a typed list, a success file; or, for §3, §5 and §6, the event's own meaning), and no server call or design choice explains it. Cite both ends: the call, and the plan line or "not in the plan".

## Run it

`bash scripts/tracking-plan-scan.sh <root>` from this skill's folder. It lists SDKs, plan files, wrappers and direct calls, then runs `event-inventory.py`: every call site, the wrapper resolved, the moment it fires, compared with the plan and with `ai/product/success/*.md`. Pass what the first groups show: `WRAPPER=<names>`, `PLAN=<file>`. `AN1` to `AN7` are §1 to §7. More than a tenth `unresolved`: read the names built at run time first. A provider call that passes one object (`capture({ event, properties })`) can print a false missing property: read the call.

Without Bash: list every call (`track`, `capture`, `logEvent`, `gtag`, `fbq`, `dataLayer.push`, the project's wrapper), in the client **and in the server**, with its name, properties and the line before it. Lay the list beside the plan, line by line, both ways.

## Classes

### 1. An event the plan does not know
Each name in the code: in the plan, for this platform? A near spelling is §3. No plan at all: one Hardening line with the list of names. Safe: page views, `identify`, automatic events. Medium.

### 2. A planned event nobody fires
Each event of the plan, and each metric and counter-metric event of each success file: where is its call? The finding opens on **the plan's or the success file's line**. Fired by another service or a tag manager: ask, and cite the answer. Medium; high for a launch metric.

### 3. One event, two names
Case, separator or tense that differs between web, mobile, server and plan. Two events that only look alike are fine. Every drifted line is named. Medium; low when only the style differs.

### 4. Properties that differ
For **each call of each event**: every required property there? The type the plan says (a number sent as text)? The same keys as the other calls? A key the plan does not have? Medium; high when a launch metric loses the property it is split by.

### 5. Counted before it happened
For **every** event whose name says something is done (purchased, completed, created, sent, cancelled): what has really happened on the line before it?
- On the click, before the `await`, or in both success and failure?
- After an `await` that only opened a checkout, saved a draft or queued a job?
Safe: a name that states the intent (started, clicked); a server event that records the confirmed result under the same id. Medium; high for a paid conversion sent to an ad platform with a value.

### 6. Sent twice
An effect that runs again because a callback or object in its list is new on every render; an event in the body of a render; client and server both sending it with no shared event id; a retried job. Safe: once per opening, when the plan says so. Medium.

### 7. Any text is an event
A wrapper that takes `string`; a direct SDK call beside a typed one. Server calls cannot use a client wrapper. Hardening; medium when §3 or §4 found drift a type would have stopped.

## Prove it

Shapes: [`product-tracking-and-plans.md`](../../../../snippets/proof-oracles/product-tracking-and-plans.md) V413 to V417. Settled cases: [`precedents/product.md`](../../../../snippets/precedents/product.md) § 10 to § 17, § 36 to § 38.

- §1, §2, §4: `event-inventory.py --plan=<file>` exits 2 before the fix, 0 after.
- §5, §6: a fake sink in a unit test. A failed write sends 0 events, a confirmed one sends 1; so does a second render.
- §7: a wrong name fails the type check.
- Vendor tools (`ampli status`, `avo status`): only when already installed, never `-u`, never a login: `NOT-RUN (auth)`.
- A high row is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.
- Never edit the plan without its owner. Moving a conversion event changes the meaning of old reports: ask.

Neighbours, each when its pack is installed: personal data in properties and events before consent, security `data-exposure-scan` (list the names, do not grade them); one flow's drop-off, business `/suggest-metrics --funnel`; whether data arrives, `launch-readiness` §3; server metrics and logs, observability.

## Output

```
<path:line>  high  §5 counted too early  <event>: <what had happened at that line, who reads the number>. Against: <plan path:line>. Fix: <…>. Proof: <run | unconfirmed: test>
§1 checked (15 → 2) · §2 2 found · §3 1 found · §4 none · §5 … · §6 … · §7 Hardening
```

All seven classes get a state. `N/A (no plan)` for §1, §4 and the plan half of §2; `N/A (no analytics calls)`; `blocked (<why>)`.
