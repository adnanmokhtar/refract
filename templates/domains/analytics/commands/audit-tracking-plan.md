---
description: "Audits analytics, tracking events, a tracking plan or cookie consent: wrong or doubled numbers, personal data sent out, events before consent. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-tracking-plan [path]

Can the numbers be trusted, and what leaves the building? Read-only: never send a test event.

Find every place that sends: calls, script tags in templates, tag-manager files, `sendBeacon`, server-side senders, the plan, the facade, the consent code. No plan is the first finding, and the audit goes on. Put every question of `.claude/lenses/analytics-review.md` to each event; faults live in the call that goes around the facade. Then trace:

- Start-up: which line loads the SDK, what must be true first, and its options (autocapture, replay, page views, persistence).
- Consent, from the stored answer to the gate, in browser and server. What happens after a "no" that follows a "yes"?
- Each property, back to its source: spread objects, URLs and error texts hide personal data.
- Each money or conversion event: who sends it, how often it can run, before or after the commit, its key, and the same event sent from the other side.
- Events in the plan that nobody sends, and sent ones not in it.

What refutes: a consent tool that blocks the script, a proxy that strips fields, the SDK's own setting at this version. In doubt it stays, as `Unconfirmed`. A tag manager can add events no file shows: say so.

## Report

```
## /audit-tracking-plan: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> events · <n> call sites · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <event>  <what leaves, or which number is wrong and which way>. Fix: <in the facade or the plan>. Verify: <test, or the network tab>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Event | Call site | In plan | Properties | Consent | Identity | Key | Sent from |
## What to do next
```

Every call site has a row, every finding a line, worst first; **!** in the lens is a BLOCKER. Name the property and the vendor, never the value. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: only open items. **GO**: neither. Name what you did not read.
