---
name: multi-channel-notify
description: "Pattern: Multi-channel notification dispatch"
kind: ai-pattern
---

# Pattern: Multi-channel notification dispatch

**Use it** when people get messages by more than one channel, or when marketing and service messages share a codebase.

**Not** for alerts to your own on-call tool, or one service mail through one provider: queue it with a unique key and stop there.

## Shape

- `notifications.send({ event, userId, category, template, data })` is the only door. It saves one row per channel and queues it, in the caller's transaction.
- A **template** declares its category, channels, languages and allowed data fields. The caller cannot choose the category, so it cannot lie about it.
- **Tables**: `notifications` (status `queued`, `sending`, `sent`, `delivered`, `bounced`, `failed`, `skipped`, with the reason; `provider_message_id`; unique `(event_key, user_id, channel)`), `preferences (user, category, channel)`, `consents` (when, where, which wording), `suppressions (address, channel, reason)`.
- A small **adapter** per provider. A table maps channel and category to provider and sender.

`event_key` comes from the cause (`order:123:shipped`), so the same event queued twice is one message.

## Example: the worker

```ts
async function deliver(id: string) {
  const n = await repo.claim(id);        // queued -> sending, in one conditional UPDATE
  if (!n) return handleStuck(id);        // see below

  const why = await blockedReason(n);    // consent, suppression by address, person and tenant limits
  if (why) return repo.finish(id, 'skipped', why);

  let msg: Rendered;
  try { msg = await render(n); }         // escaped; a missing field or language throws
  catch (e) { return repo.fail(id, 'template', e); } // our fault: alert, do not retry

  try {
    const { messageId } = await adapterFor(n).send(msg, { idempotencyKey: n.id }); // used if supported
    await repo.finish(id, 'sent', messageId);        // accepted, not delivered
  } catch (e) {
    if (isBadAddress(e)) { await suppress(n, e); return repo.finish(id, 'failed', e.code); }
    if (surelyNotSent(e)) { await repo.requeue(id); throw e; } // 429, refused connection: queue retries
    return repo.finish(id, 'failed', 'unknown_outcome');       // timeout: it may have gone out
  }
}
```

`handleStuck` acts only on a row in `sending` for longer than the send timeout; a finished one, or one another worker is sending now, is left alone. A row left in `sending` by a crash also has an unknown outcome. Ask the provider by your reference where it can be asked. Else repeat it when a second copy is harmless (security, codes) and leave it when it is not (marketing, texts that cost money).

## Provider webhooks

Verify the signature, find the row by `provider_message_id`, and move the status only forward: "delivered" may arrive before "sent". Permanent bounce or complaint: suppress the address. Handle every record in a batch, not only the first. "Opened" is not reliable: mail apps load images by themselves.

## Critical messages

For a code or a reset, give the person a "send by text instead" button, to a number they verified before. Do not wait in memory for a bounce: it can take hours, and a restart forgets it.

## Unsubscribe

A signed link naming person and category. The mail client's one-click POST works without a session. A plain GET only shows a page: scanners open links, and must not unsubscribe people. Unsubscribing at the provider and in your app update the same row.

## Prove it

- Opt out after queueing: skipped at send.
- The same event twice: one message.
- Provider times out: the policy for that category holds.
- Bounce webhook: the next send to that address is skipped.
- A name containing `<a href=…>`: shown as text.
- A marketing template without unsubscribe headers: the build fails.
