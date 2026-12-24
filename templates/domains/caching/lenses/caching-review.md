# Caching lens: domain `caching`

Read by `@performance-reviewer` on top of its own review. Cite `path:line`; say who gets a wrong value, how long. Read the loader and every write too.

## Checklist

**Who can meet this value**
- What does the loader's result depend on: tenant, role, permissions, language, currency, flags? Is each in the key?
- Do tenant and permissions come from the session?
- Is it a permission decision, a secret or personal data?
- Can a CDN, browser or framework cache keep a signed-in answer?
- Is the key built by the shared builder? Can free text make endless keys?

**How long is it wrong**
- Does it end, with some randomness?
- Which writes change it: service, job, import, admin, raw SQL? Does each clear it, and the lists and totals it feeds?
- Is the clear after the commit? Can a slow reader put the old value back?
- Do other nodes hear it?
- Does a new value shape get a new key?
- Is it used to decide money, stock or a limit?

**When it is missing**
- A hot key expires under many requests: how many loads?
- Does a waiter have a limit, and a lock an end?
- Is "not found" kept for seconds only? Can an error be stored as empty?

**When it is down**
- Is there a timeout, then the source? How many at once?
- Is anything only in the cache: an accepted write, a session, a lock?
- Can memory grow without limit in the process?

**Seen**
- Hits, misses and errors per kind of key?

## Severity

- **BLOCKER**: something the value depends on is not in the key, or comes from the request; permission decision, secret or unowned personal data shared; a write that never clears a value with no near end; no guard on a hot, costly key; the only copy of a write.
- **HIGH**: no end, or one shared by many keys; error or empty kept long; request fails or hangs when the cache is down; clear before commit.
