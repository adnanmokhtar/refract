---
description: "Use when asked how a request, event or job works end to end, or before changing a flow: follows it from the entry to the database, outside calls and the answer, with a file and line at each step, and names what is missing on the way. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /trace-flow <METHOD path | event | job | function>

Follows one flow by reading the code. It changes nothing.

## Steps

1. **Find the entry.** Several matches: ask which. One flow for each run.
2. **Walk it**: middleware and guards, validation, handler, use case, repository or query, transaction, events and jobs it starts, outside calls, cache, the answer. Go into each function called. At each step write `path:line`, what goes in, what comes out, and what happens when it fails. Never "the service" or "somewhere downstream".
3. **Ask of each step**: is the tenant and the permission applied; is there a timeout, a limited retry; what is left half done if the next step fails; can a repeat do it twice; would a log, metric or trace show the failure?
4. **For each gap, search the sibling flows for the same shape** and list every place. One place is a bug; three or more is a missing rule: say so. `Only here` is also an answer; write it.
5. A tenant or permission gap goes first in the report, marked for `/security-audit`.

**Numbers.** Source code holds no measurements. Write a latency, a cost, a throughput or "the index works" only with where it was measured (the query, the trace, `EXPLAIN` and when). Otherwise write `unmeasured`. A timeout, a retry count, a cache time or a page limit is in the code: cite its line.

## Output

```
## /trace-flow: <entry>   <n> steps
1. <path:line>  <what it does>  in <…> → out <…>   fails: <what the caller gets>
2. …
Outside calls: <who> <path:line>  timeout <…>  retry <…>  if it is down <…>
Writes: <table> <path:line>  transaction <opens where | none>   Starts: <event or job>
Gaps:
  <path:line>  <what is missing and what it causes>   also at: <each path:line | only here>   next: </fix-bug | /add-telemetry | /security-audit | ADR>
Unmeasured: <what no source gave>
```

`/add-telemetry` comes with the observability pack; without it, name the log or metric to add in the project's own logger. To run the flow instead of reading it: `/endpoint-test`.
