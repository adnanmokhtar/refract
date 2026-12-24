---
name: webhook-receiver
description: "Pattern: Inbound webhook flow (verify → dedupe → process)"
kind: ai-pattern
---

# Pattern: Inbound webhook flow (verify → dedupe → process)

**Use it** for every message a provider posts to you.

**Not** for calls between your own services (their own sign-in), or when you can only ask the provider (a poll with a saved position).

## Shape

```
raw bytes → signature and time → one row per event (unique key) → 2xx
                                         ↓
                                   job: status 'new' → work → 'done' | 'failed', tried again
daily: provider's list compared with our rows
```

## Example

```ts
app.post('/webhooks/:provider', { config: { rawBody: true }, bodyLimit: MAX_BODY }, async (req, res) => {
  const p = providers.get(req.params.provider);
  if (!p) return res.code(404).send();
  if (!p.verify(req.rawBody, req.headers, p.secrets())) {       // current and previous secret
    log.warn({ provider: p.name, ip: req.ip }, 'webhook_bad_signature');
    return res.code(401).send();
  }
  const events = p.split(JSON.parse(req.rawBody.toString('utf8')));  // some send many in one
  const ids = await db.tx((tx) => tx.webhookEvents.insertNew(        // ON CONFLICT DO NOTHING
    events.map((e) => ({ provider: p.name, account: e.account, key: e.key, type: e.type, body: e.raw, status: 'new' })),
  ));                                                                // cannot store: throws, 5xx, they retry
  await queue.addBulk(ids).catch(() => {});                          // lost? the sweep finds rows still 'new'
  return res.code(200).send();
});

export function verifyHmac(raw: Buffer, given: string | undefined, secrets: string[]): boolean {
  if (!given) return false;
  const g = Buffer.from(given.replace(/^sha256=/, ''), 'hex');
  return secrets.some((s) => {
    const want = createHmac('sha256', s).update(raw).digest();
    return g.length === want.length && timingSafeEqual(g, want);
  });
}

async function work(id: string) {
  const e = await webhookEvents.claim(id);                    // 'new' or 'failed' → 'working', with a lease
  if (!e) return;                                             // someone has it, or it is done
  const tenant = await accounts.tenantOf(e.provider, e.account);
  if (!tenant) return webhookEvents.park(id, 'no_tenant');    // alert; can be run again after the fix
  await runAsTenant(tenant, () => handlers[e.type]?.(e) ?? log.info({ type: e.type }, 'webhook_ignored'));
  await webhookEvents.done(id);                               // after the effect: effects must survive a repeat
}
```

Better still, write the effect and `done` in one transaction. Calls to others go through the outbox, with a key.

A sweep takes rows that stay `new`, or `working` past their lease. After the last try: `dead`, an alert with an owner, and a button to run it again.

## Answers

| Case | Answer |
|---|---|
| bad or missing signature, too old | 401 |
| seen before | 200 |
| unknown type, unknown tenant, our own error later | 200, stored |
| cannot store | 5xx |
| the set-up question some ask (`GET` with a challenge) | the challenge, if the token fits |

## Which key

| Provider | Key |
|---|---|
| Stripe | `event.id` |
| GitHub | `X-GitHub-Delivery` |
| Shopify | `X-Shopify-Webhook-Id` (`Event-Id` is shared by several deliveries) |
| Slack | `event_id` |
| WhatsApp message | `messages[].id` |
| WhatsApp delivery notice | `statuses[].id` **and** `status` |
| Twilio status callback | `MessageSid` and `MessageStatus` |

Read the provider's current page for its signing scheme, time limit for an answer, and retries. They change.

## Work in the request?

Only when it is one short write in the same transaction as the event row. Anything that calls out goes to the job.

## Prove it

- `/simulate-webhook`, also with `--tamper`.
- The same event twenty times at once: one effect.
- Kill the worker in the middle: done after the lease, once.
- A batch whose second event fails: the others are done.
- "Shipped" before "paid": the final state is right.
- Change the secret with traffic running: nothing refused.
- Stop the queue, post, start it: the sweep finds the event.
