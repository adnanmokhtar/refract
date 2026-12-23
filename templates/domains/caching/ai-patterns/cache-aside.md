---
name: cache-aside
description: "Pattern: cache-aside with a scoped key, one loader, clear on write, and the source when the cache is down"
kind: ai-pattern
---

# Pattern: cache-aside

**Use it** for reads that are frequent, costly and may be a little old: a record by id, a rendered view, a total. **Not** for a balance or stock you are about to change, for a decision about permission, or for a query that is already fast: measure first, a missing index is the cheaper cure.

```ts
type Scope = { tenantId: string; view: string };      // from the session; view = hash of role, permissions, language

// Changing the version hides every reader's copy at once, with no search for keys.
const verKey = (t: string, entity: string, id: string) => `ver:${entity}:t${t}:${id}`;

async function version(t: string, entity: string, id: string) {
  const k = verKey(t, entity, id);
  await redis.set(k, newId(), "PX", DAY, "NX");       // random, not a counter: a lost counter would revive old copies
  return (await redis.get(k)) ?? newId();
}

async function getOrLoad<T>(s: Scope, entity: string, id: string, ttlMs: number, load: () => Promise<T | null>) {
  let key: string, hit: string | null;
  try {                                               // the client has a short timeout and no offline queue
    key = `${entity}:s3:t${s.tenantId}:p${s.view}:${id}:${await version(s.tenantId, entity, id)}`;
    hit = await redis.get(key);
  } catch {
    metrics.inc("cache.down", { entity });
    return sourceGate.run(load);                      // capped: the database cannot take all the traffic
  }
  if (hit !== null) return (JSON.parse(hit) as { v: T | null }).v;

  return oncePerProcess(key, () => oneAcrossNodes(key, async () => {
    const v = await load();                           // throws on an error: an error is never stored
    const ms = v === null ? 5_000 : ttlMs * (0.9 + Math.random() * 0.2);
    await redis.set(key, JSON.stringify({ v }), "PX", Math.round(ms)).catch(() => metrics.inc("cache.down", { entity }));
    return v;
  }));
}

// Write: source first, then the version, after the commit.
await db.transaction((tx) => products.update(tx, tenantId, id, patch));
await redis.set(verKey(tenantId, "product", id), newId(), "PX", DAY);
await redis.set(verKey(tenantId, "product-list", categoryId), newId(), "PX", DAY);
```

`oneAcrossNodes` takes a short lock (`SET NX PX`). Who misses it waits a few hundred milliseconds, reads again, then loads through `sourceGate`. Release only your own lock: compare the token and delete in one script.

A loader that started before the write stores under the old version, which nobody reads. With a plain delete, that late store brings the old value back.

## The choices

- **Clear or expire.** Clear when a wrong value costs something, and keep an end as the net: a crash between commit and clear leaves the old value until then. For what must clear, send it through the outbox.
- **Memory in each process.** Other nodes do not hear a delete. Seconds only, with a size limit, or a published message plus an end.
- **Very hot keys.** Keep "fresh until" with the value; after it, answer with the old one while one caller refreshes. Say how old it may get.
- **After a deploy.** A new value shape takes a new number (`s3`). The cache starts cold: warm the hot keys, or lean on the cap.

## What goes wrong

| Seen | What it does |
|---|---|
| key is `product:${id}`, loader filters by viewer | an admin's view goes to everyone |
| cleared inside the transaction | the old value is back before the commit |
| record cleared, list and count not | the page and the list disagree |
| `catch { return null }`, then stored | "not found" for an hour after one slow second |
| a key named by free text or a query string | the cache fills with entries read once |

Rule: `.claude/rules/caching-discipline.md`.
