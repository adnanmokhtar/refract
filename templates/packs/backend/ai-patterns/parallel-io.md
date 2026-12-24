---
name: parallel-io
description: "Pattern: Parallel I/O"
kind: ai-pattern
pack: backend
---

# Pattern: Parallel I/O

> **Hard rule:** independent outside calls overlap, through this project's own helper, with a limit. Never inside a transaction, never without a limit on a list the client sizes.

## When NOT to apply

A call that needs the last one's result; a strict order; a transaction (one connection: it deadlocks or runs in sequence anyway); a source with a batch call; three or fewer known calls where the gain is small.

> **Project-specific** (filled at setup from `.claude/_extracted-codebase.md` and `.claude/_extracted-idioms.md`; not found means `NOT FOUND`, never a guess):
>
> - **Concurrency primitive in use**: `<extracted>`
> - **Project-shipped helper(s)**: `<path:line>`
> - **Default concurrency caps observed**: outbound `<N>`; database `<below the pool size>`; CPU `<cores>`
> - **Cancellation primitive**: `<extracted>`
> - **Good examples here**: `<file:line>`
>
> No helper: use a library already in the manifest. Neither: say so, mark the code `[UNANCHORED]`, and do not use it on a list the client sizes.

## Which one

| Case | Use |
|---|---|
| a few different reads | `Promise.all`, `gather`, `errgroup` |
| the same call for many items | one batch call; else the helper with a limit |
| some may fail | `allSettled`, `return_exceptions=True`; say which failed |
| writes to one key | one atomic statement, not parallel writes |

```ts
// runWithLimit is this project's helper (see above)
const results = await runWithLimit(ids, (id, signal) => http.get(`/stock/${id}`, { signal, timeout: 2000 }), {
  concurrency: 8,              // below the provider's limit of 10
  cancelOnError: true,
});
```

## Traps

`await` inside the loop is still sequence · a limit above the pool size only moves the queue · one slow call holds the batch: a timeout each, below the request's own · tasks that add to one shared object race: return and join · `Promise.race` on writes is a bug · a limit does not save memory: stream a huge set.

## Detectors

1 waits in sequence that do not depend on each other (say why) · 2 no limit, worst when the client sizes the list · 3 many calls where a batch exists · 4 a limit above its resource, or with no reason · 5 parallel inside a transaction · 6 no timeout per call (read the client's defaults first). How to convert: `parallelize-independent-ops`.
