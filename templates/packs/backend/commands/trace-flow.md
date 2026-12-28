---
description: "Follows one request, event or job through the code from entry to database, outside calls and answer, with a file and line at each step, and names what is missing on the way. Read-only. To run it instead: /endpoint-test."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /trace-flow <METHOD path | event | job | function>

Follows one flow by reading the code. It changes nothing. Several matches for the entry: ask which.

## Steps

1. **Walk it** into each function called: middleware and guards, validation, handler, use case, query, transaction, events and jobs it starts, outside calls, cache, the answer. At each step `path:line`, what goes in, what comes out, and what happens when it fails. Never "somewhere downstream".
2. **Ask of each step**: is the tenant and the permission applied; a timeout, a limited retry; what is left half done if the next step fails; can a repeat do it twice; would a log, metric or trace show the failure?
3. **For each gap, search the sibling flows for the same shape** and list every place. Three or more is a missing rule: say so. `Only here` is also an answer; write it.
4. A tenant or permission gap goes first in the report, marked for `/security-audit`.

**Numbers.** Source code holds no measurements. A latency, a throughput or "the index works" is written only with where it was measured (the query, the trace, `EXPLAIN` and when); otherwise `unmeasured`. A timeout, a retry count, a cache time or a page limit is in the code: cite its line.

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

`/add-telemetry` comes with the observability pack; without it, name the log or metric to add in the project's own logger.
