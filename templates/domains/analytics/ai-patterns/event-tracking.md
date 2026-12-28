---
name: event-tracking
description: "Pattern: event tracking, typed plan, consent first, no personal data, counted once, never blocking"
kind: ai-pattern
---

# Pattern: event tracking

For product events: funnels, conversion, feature use, retention. Security and admin actions go to the audit log, latency and errors to metrics.

One facade holds the plan (each event: consent class, typed properties, unknown keys stripped, a key for what counts), the consent gate, identity and the queue. Only it imports a vendor's SDK. `track` returns `void`, so there is nothing to await; a bad event is counted, not thrown.

- **Consent** has three answers: send, hold, drop. Before an answer, hold or drop; held events go on yes and are deleted on no; after a "no", stop the SDK and clear. Global Privacy Control (`Sec-GPC`) has legal force in some places, Do Not Track is retired, and a stored "no" beats both.
- **Where it is sent from.** Would a lost, doubled or invented event change a decision? Then the server sends it, from an outbox row in the order's transaction: an ad blocker cannot stop it, a crash cannot lose it. The browser sends clicks and views. The same event from both doubles everything evenly, so nobody sees it.
- **The key** names the one thing that happened. `upgrade:free->pro` merges every customer into one event. Vendors remember a key for hours or days, so your own warehouse removes duplicates by it too.
- **The in-memory queue** loses its content on a crash: fine for clicks. It has a maximum, a flush at shutdown, a limit on tries and a count of drops.
- **Sign-in** joins the anonymous id to the user once, after consent. **Sign-out** resets it, or the next person on that device is the first one.
- **Time**: send `occurredAt`; the vendor's arrival time puts late events in the wrong day.
- **Frequent events** (scroll, polling) are sampled, and the rate goes with them.
- **A changed meaning is a new version.** A renamed property makes a funnel go flat in silence.
- **Erasure** reaches the vendor too: keep the map from user to `analyticsId`.
