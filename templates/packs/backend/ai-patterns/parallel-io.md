---
name: parallel-io
description: "Running independent outside calls together under a limit, and converting a loop that waits for one call after another. Not for calls inside a transaction or that need the last result."
kind: ai-pattern
pack: backend
---

# Pattern: Parallel I/O

> **Hard rule:** independent outside calls overlap, through this project's own helper, with a limit. Never inside a transaction, never without a limit on a list the client sizes.

> **Project-specific** (filled at setup from `.claude/_extracted-codebase.md` and `.claude/_extracted-idioms.md`; not found means `NOT FOUND`, never a guess):
>
> - **Concurrency primitive in use**: `<extracted>`
> - **Project-shipped helper(s)**: `<path:line>`
> - **Default concurrency caps observed**: outbound `<N>`; database `<below the pool size>`; CPU `<cores>`
> - **Cancellation primitive**: `<extracted>`
> - **Good examples here**: `<file:line>`
>
> No helper: use a library already in the manifest. Neither: say so, mark the code `[UNANCHORED]`, and do not use it on a list the client sizes.

One batch call first; then parallel with a limit; writes to one key are one atomic statement, never parallel writes.

## Converting a loop

1. **Find and time it.** Time the route or job three times, take the middle. In the noise already: change nothing.

```bash
rg -nU 'for \((const|let) [^;)]+ of [^;{]+\) \{[^}]*await ' -g '*.{ts,js}' .
rg -n '\.forEach\(\s*async ' -g '*.{ts,js}' .              # all at once, no limit, nobody waits for it
rg -nU 'for [^\n:]+ in [^\n]+:\s*\n\s*(\w+ = )?await ' -g '*.py' .
rg -nU 'for [^\n{]+ range [^\n{]+ \{[^}]*\.\w+\(ctx, ' -g '*.go' .
```

2. **Prove the calls independent.** No call uses an earlier value; no two write one row or key, nor read what another writes; not inside a transaction; the order means nothing (a queue, an append-only log, a key sequence); the other side takes that many at once; there is no batch form. One "no": stop, say which, and offer the right way.
3. **Set the limit**, and divide it by the number of server processes. One provider: 5, or half its rate limit if lower. Database reads: below the pool size with room left; writes 1 to 4. Cache 10 to 50. Files 4 to 16. CPU: the cores, in workers. Unsure: 8.
4. **Say what one failure does.** Default: the first cancels the rest. In Python a bare `gather` lets them run on, `TaskGroup` cancels them. Partial results allowed: log the failures with a count, never return a partial answer as a whole one.
5. **Test the limit, not the clock:** count what is running and assert the peak; one failure in the middle, and what the caller gets.
6. **Time it again.** No better: put the loop back. Much worse than the sum says: the other side is the limit, lower the number.

Report: `<path:line>: <n> calls in a row → at most <limit>, helper <path:line>, on failure <cancel | collect>, <ms> → <ms> (middle of 3)`, or `Refused: <the no> → <the right way>`.

## Traps

`await` inside the loop is still sequence · a limit above the pool size only moves the queue · one slow call holds the batch: a timeout each, below the request's own (read the client's default first) · tasks that add to one shared object race: return and join · `Promise.race` on writes is a bug · a limit does not save memory: stream a huge set.
