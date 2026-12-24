---
description: "Use when asked to audit, review or check analytics, tracking, events, a tracking plan or cookie consent: wrong numbers, personal data sent out, events before consent. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-tracking-plan [path]

Can the numbers be trusted, and what leaves the building? Read-only: never send a test event.

## How to run

1. **Find every place that sends**: `rg -n 'track\(|capture\(|identify\(|\.page\(|logEvent|gtag|dataLayer|sendBeacon|segment|amplitude|mixpanel|posthog|fbq'`, script tags in templates, tag manager files, server-side senders, the plan, the facade, the consent code. No plan: that is the first finding, and the audit goes on.
2. **Read those files whole, freely, first.** Note everything wrong, of any kind, with `path:line`.
3. **Then put every question of `.claude/lenses/analytics-review.md` to each event in turn.** The call that goes around the facade is where faults live.
4. **Trace:**
   - Start-up: which line loads the SDK, and what must be true before it runs? Read its options: autocapture, replay, page views, persistence.
   - Consent, from the stored answer to the gate, in the browser and on the server. What happens after a "no" that follows a "yes"?
   - Each property, back to its source. Spread objects, URLs and error texts hide personal data.
   - Each money or conversion event: who sends it, how many times it can run, before or after the commit, its key. Search for the same event sent from the other side.
   - Each event in the plan that nobody sends, and each sent one that is not in it.
5. **Refute.** Drop a note only when you can quote what makes it right: a consent tool that blocks the script, a proxy that strips fields, the SDK's own setting at this version. In doubt it stays, as `Unconfirmed`. A tag manager can add events no file shows: say so.
6. **Print everything that stands**, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-tracking-plan: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> events · <n> call sites · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <event>  <what leaves, or which number is wrong and which way>. Fix: <in the facade or the plan>. Verify: <test, or the network tab>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Event | Call site | In plan | Properties | Consent | Identity | Key | Sent from |
## What to do next
```

- Every call site has a row; every confirmed finding has its own line, worst first. Name the property and the vendor, never the value.
- Severity as in the lens. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: none, but n open items. **GO**: neither.
- Name what you did not read.
