---
name: event-tracking
description: "Pattern: event tracking, typed plan, consent first, no personal data, counted once, never blocking"
kind: ai-pattern
---

# Pattern: event tracking

**Use it** for product events: funnels, conversion, feature use, retention. **Not** for security or admin actions (audit log), for latency and errors (metrics and traces), or for loading your own warehouse (a pipeline).

```ts
// plan.ts: the only events that exist. A new property is a change to this file.
export const PLAN = {
  CheckoutStarted: { consent: "analytics", props: z.object({ cartId: z.string(), itemCount: z.number() }).strip() },
  OrderPlaced: {
    consent: "analytics",
    props: z.object({ orderId: z.string(), valueMinor: z.number().int(), currency: z.string() }).strip(),
    key: (p: { orderId: string }) => `order:${p.orderId}:placed`,        // must be unique across all users
  },
} as const;

track<K extends keyof typeof PLAN>(name: K, props: Props<K>, ctx: ServerContext): void {   // void: nothing to await
  const spec = PLAN[name];
  const choice = this.consent.for(ctx, spec.consent);                    // send, hold or drop
  if (choice === "drop") return;
  const checked = spec.props.safeParse(props);                           // unknown keys are removed here
  if (!checked.success) return this.metrics.count("analytics.bad_event", { name });
  this.queue.add({
    name, props: checked.data,
    messageId: "key" in spec ? spec.key(checked.data as never) : randomUUID(),
    distinctId: ctx.session.analyticsId,                                 // random, made for analytics
    occurredAt: ctx.now.toISOString(),
    held: choice === "hold",                                             // sent on yes, deleted on no
  });
}
```

## The choices

- **Where it is sent from.** Would a lost, doubled or invented event change a decision? Then the server sends it, from an outbox row written in the same transaction as the order (`ai/patterns/queue-producer-consumer.md`). An ad blocker cannot stop it and a crash cannot lose it. The browser sends clicks and views only.
- **The in-memory queue** loses its content on a crash. Fine for clicks, not for orders. It has a maximum, a timer, a flush at shutdown, and a limit on tries.
- **The key** names the one thing that happened. `upgrade:free->pro` is wrong: it merges every customer into one event. Vendors remember a key for hours or days only, so your own warehouse also removes duplicates by it.
- **Sign-in and sign-out.** Join the anonymous id to the user once, after consent. On sign-out reset it, or the next person on that device is counted as the first.
- **Time.** `occurredAt` is when it happened; the vendor's arrival time puts late events in the wrong day.
- **Deletion.** When a user is erased, the vendor is told too; keep the map from user to `analyticsId`.

## What goes wrong

| Seen | What it does |
|---|---|
| the SDK starts in the app shell | cookies and a page view before the banner is answered |
| `page()` on `/reset?token=…&email=…` | secrets in the vendor's reports |
| `userId: req.body.userId` | anyone can write anyone's history |
| a new `messageId` on each try | revenue counted twice |
| the event sent before the commit | orders that never existed |
| the same event from browser and server | everything counted twice, evenly, so nobody sees it |
| `identify(user.id)` with 12345 | the vendor can count and join your users |

Rule: `.claude/rules/analytics-tracking-discipline.md`.
