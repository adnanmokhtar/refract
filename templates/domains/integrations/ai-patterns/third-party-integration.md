---
name: third-party-integration
description: "Pattern: Third-party integration (token-vaulted, rate-aware, retried, drift-reconciled)"
kind: ai-pattern
---

# Pattern: Third-party integration (token-vaulted, rate-aware, retried, drift-reconciled)

**Use it** when you hold a tenant's credential for a vendor, or copy a vendor's data into your store.

**Not all of it** for one server-owned key and a stateless lookup (keep the client, drop vault and sync), a pass-through that stores nothing (drop upsert and comparison), or webhooks in with no calls out (the webhook domain covers those).

## Shape

1. **Vault**: `connections(tenant_id, provider, access_token_enc, refresh_token_enc, expires_at, refresh_lease_until, status)`. Status: `pending`, `connected`, `needs_reauth`, `revoked`.
2. **Client**, in this order: breaker, shared rate limiter, fresh token, call with a timeout that aborts the request, retry. The breaker counts timeouts, network errors and 5xx, not the vendor's 4xx: one bad record must not cut everyone off. After the cool-down it lets **one** probe through; code that only ever checks `open` never recovers.
3. **Write**: upsert on the vendor's id with an age guard; event id and effect in one transaction.
4. **Inbound**: signature on raw bytes, schema, queue, 2xx.
5. **Compare**: below.

## Example: refresh once, with no transaction across the call

Adapt names to the project's own database, clock and OAuth helpers.

```ts
async function freshToken(tenantId: string, provider: string): Promise<string> {
  const c = await db.connections.connected(tenantId, provider); // tenant from the session
  if (!c) throw new ConnectionNotFound(provider);
  if (c.expiresAt > soon()) return kms.decrypt(c.accessTokenEnc);

  // One statement claims the refresh. A crashed holder's lease runs out by itself.
  const claimed = await db.queryOne(
    `UPDATE connections SET refresh_lease_until = now() + interval '30 seconds'
      WHERE id = $1 AND expires_at = $2
        AND (refresh_lease_until IS NULL OR refresh_lease_until < now())
      RETURNING refresh_token_enc`, [c.id, c.expiresAt]);
  if (!claimed) return waitForNewToken(c.id); // bounded wait, re-reads the row

  try {
    const t = await oauth.refresh(provider, await kms.decrypt(claimed.refresh_token_enc)); // no tx open
    await db.query(
      `UPDATE connections SET access_token_enc = $2,
              refresh_token_enc = COALESCE($3, refresh_token_enc), -- not every vendor rotates
              expires_at = $4, refresh_lease_until = NULL WHERE id = $1`,
      [c.id, await kms.encrypt(t.access), t.refresh ? await kms.encrypt(t.refresh) : null, t.expiresAt]);
    return t.access;
  } catch (e) {
    if (!(e instanceof InvalidGrant)) throw e; // transient: the lease expires, the next caller retries
    await db.query(`UPDATE connections SET status = 'needs_reauth' WHERE id = $1`, [c.id]); // committed
    await notifyTenant(tenantId, provider);
    throw new NeedsReauth(provider);
  }
}
```

The lease must outlast the refresh call's timeout. Marking `needs_reauth` inside a transaction that then throws rolls the mark back.

## Comparing with the vendor

- **Changes**: list "changed since", starting a little before the last start time; upserts make the overlap harmless. Move the cursor only after every page succeeded.
- **Deletions**: a "changed since" list cannot show them, and treating unlisted rows as gone deletes everything that did not change. Use the vendor's deleted feed, or a complete list of ids, and act only when it finished. Prefer a soft delete, and stop for a person when it would remove an unusual share.
- Spread tenants over the hour; use the same client, so limits hold.
- Record added, changed, removed. A number that keeps rising means webhooks are being lost.

## Prove it

- Two callers with an expired token: one refresh request.
- The vendor hangs: calls fail at the timeout, then fail fast, then recover after one probe.
- The same event twice, and an older one after a newer one: one row, newest values.
- Tenant A with tenant B's connection id: not found.
