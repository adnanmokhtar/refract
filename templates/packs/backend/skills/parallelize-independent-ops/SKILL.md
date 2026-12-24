---
name: parallelize-independent-ops
description: "Use when asked to speed up a loop that waits for one call after another (a route, batch or report doing N awaits in a row): runs them side by side under a limit, with the project's own helper, and measures before and after. Refuses when the calls depend on each other."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# parallelize-independent-ops

Turns one-at-a-time waiting into a bounded number at once. The rule is `concurrency-discipline.md`; the project's shape is `ai/patterns/parallel-io.md`.

## 1. Find it, and measure

A wait inside a loop on a database, cache, HTTP, queue or disk call; also `forEach(async …)`, which runs all at once with no limit. Time the route or job three times and take the middle. Three items known when the code was written, or time already in the noise: change nothing.

```bash
rg -nU 'for \((const|let) [^;)]+ of [^;{]+\) \{[^}]*await ' -g '*.{ts,js}' .
rg -n '\.forEach\(\s*async ' -g '*.{ts,js}' .
rg -nU 'for [^\n:]+ in [^\n]+:\s*\n\s*(\w+ = )?await ' -g '*.py' .
rg -nU 'for [^\n{]+ range [^\n{]+ \{[^}]*\.\w+\(ctx, ' -g '*.go' .
```

## 2. Prove the calls are independent

All must be yes. One no: stop, say which, and offer the right way (one batch call, one SQL statement, or leave it in order).

- No call uses a value from an earlier one.
- No two calls write the same row or key, and none reads what another writes.
- The loop is not inside a database transaction.
- The order carries no meaning (a queue in order, an append-only log, a key sequence).
- The other side accepts that many at once.
- There is no batch form (`WHERE id IN`, a bulk route). If there is, use it.

## 3. Write it

Use the helper the project already uses and name the code you copied. None: `p-limit` in Node, `TaskGroup` with a `Semaphore` in Python, `errgroup` with `SetLimit` in Go, a bounded executor on the JVM, `Parallel.ForEachAsync` in .NET; a new package needs a decision record.

```ts
const limit = pLimit(8);
const ac = new AbortController();
try {
  return await Promise.all(items.map((it) => limit(() => load(it, { signal: ac.signal }))));
} catch (e) { ac.abort(); throw e; }   // the others stop too
```

- **Limit.** One provider: 5, or half its rate limit if lower. Database reads: below the pool size with room left; writes 1 to 4. Cache 10 to 50. Files 4 to 16. CPU work: the number of cores, in workers. Unsure: 8. Several server processes multiply it.
- **Time.** Each call has a deadline inside the request's own.
- **Failure.** Default: the first failure cancels the rest. In Python a bare `gather` lets them run on; `TaskGroup` cancels them. A timeout around the group is a different thing and replaces neither. For a batch that may partly fail: collect every result, log the failures with a count, and never return a partial answer as a whole one. Say which you chose.

## 4. Test and measure again

- Test the limit, not the clock: count how many are running and assert the peak never passes it. A time assertion is flaky.
- Test one failure in the middle: what the caller gets, and that the rest stopped.
- Same three timings. No better: put the loop back. Much worse than the sum says: the other side is the limit; lower the number.

## Output

```
<path:line>: <n> calls in a row → at most <limit> at once   helper: <name, mirrors path:line>
Independent: <the six answers>   On failure: <cancel | collect>
Measured: before <ms> · after <ms> (middle of 3)   Tests: peak ≤ <limit>, one failure
```

Or: `Refused: <the answer that was no> → <the right way>`.
