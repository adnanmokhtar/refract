---
name: cache-aside
description: "Pattern: cache-aside with a scoped key, one loader, clear on write, and the source when the cache is down"
kind: ai-pattern
---

# Pattern: cache-aside

For reads that are frequent, costly and may be a little old. Not before measuring: a missing index is the cheaper cure.

**A version in the key** clears every reader's copy at once, with no search for keys:

```ts
// view = hash of role, permissions, language, from the session. s3 = shape of the value, raised at a change.
const verKey = `ver:${entity}:t${tenantId}:${id}`;
await redis.set(verKey, newId(), "PX", DAY, "NX");   // random, not a counter: a lost counter would revive old copies
const key = `${entity}:s3:t${tenantId}:p${view}:${id}:${await redis.get(verKey)}`;
// after the commit of a write: a new id in the record's version and in that of each list it feeds
```

A loader that started before the write stores under the old version, which nobody reads. With a plain delete, that late store brings the old value back.

- **Loading.** One caller per process, then one across nodes by a short lock (`SET NX PX`, released by comparing the token and deleting in one script). Who misses it waits a few hundred milliseconds, reads again, then loads through the cap.
- **Cache down.** A short client timeout and no offline queue, then the source through a gate that caps how many ask at once.
- **Not found** is kept for seconds; an error throws and is never stored.
- **Clear or expire.** Clear when a wrong value costs something, and keep an end as the net: a crash between commit and clear leaves the old value until then. What must clear goes through the outbox.
- **Memory in each process.** Other nodes do not hear a delete: seconds only, with a size limit, or a published message plus an end.
- **Very hot keys.** Keep "fresh until" with the value; after it, answer with the old one while one caller refreshes. Show the age where people decide by it.
- **After a deploy** the cache starts cold: warm the hot keys, or lean on the cap.
- **Free text in a key** fills the cache with entries read once.
- **Signed-in answers**: `Cache-Control: private` or `no-store`; `Vary` alone is easy to miss.
- **`KEYS pattern*`** stops the Redis server while it looks.
- **Sessions, locks, queues and limits** do not live in an instance that may evict them.
