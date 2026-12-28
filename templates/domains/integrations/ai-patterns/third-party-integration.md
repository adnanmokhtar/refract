---
name: third-party-integration
description: "Pattern: Third-party integration (token-vaulted, rate-aware, retried, drift-reconciled)"
kind: ai-pattern
---

# Pattern: Third-party integration (token-vaulted, rate-aware, retried, drift-reconciled)

When you hold a tenant's credential for a vendor, or copy a vendor's data into your store. One server-owned key and a stateless lookup needs the client only.

- **Vault**: `connections(tenant_id, provider, access_token_enc, refresh_token_enc, expires_at, refresh_lease_until, status)`; status `pending`, `connected`, `needs_reauth`, `revoked`. Decrypt only at the call. On disconnect, revoke at the vendor and delete here.
- **Client, in this order**: breaker, shared rate limiter, fresh token, call with a timeout that aborts the request, retry. The breaker counts timeouts, network errors and 5xx, not 4xx: one bad record must not cut everyone off. After the cool-down it lets **one** probe through; code that only ever checks `open` never recovers. A breaker per tenant when the vendor limits by account.
- **Write**: upsert with an age guard; event id and effect in one transaction.
- **Inbound**: signature on raw bytes, schema, queue, 2xx.

## Refresh once, with no transaction across the call

```sql
UPDATE connections SET refresh_lease_until = now() + interval '30 seconds'
 WHERE id = $1 AND expires_at = $2
   AND (refresh_lease_until IS NULL OR refresh_lease_until < now())
 RETURNING refresh_token_enc;      -- no row: somebody else refreshes; wait, bounded, and read again
```

Save access token, expiry and refresh token in one update; not every vendor rotates, so `COALESCE` the old one. The lease outlasts the call's timeout, and a crashed holder's lease runs out by itself. `invalid_grant`: commit `needs_reauth`, tell the tenant, then throw; inside a transaction that throws, the mark is rolled back. Any other error is transient.

## Comparing with the vendor

- **Changes**: list "changed since", starting a little before the last start; upserts make the overlap harmless. Move the cursor only after every page succeeded.
- **Deletions**: such a list cannot show them, and treating unlisted rows as gone deletes everything that did not change. Use the vendor's deleted feed or a complete list of ids that finished. Prefer a soft delete, and stop for a person when it would remove an unusual share.
- Spread tenants over the hour, through the same client. A rising count of repaired rows means webhooks are being lost.

Prove: two callers with an expired token make one refresh request; a hanging vendor fails at the timeout, then fast, then recovers after one probe; an older event after a newer one changes nothing.
