---
name: memory-leak-hunt
description: "Use when a running process's memory keeps climbing under steady load, or it is killed and restarted for memory. Compares heap snapshots over time, names what grows and what holds it, and proves the fix with a flat soak. To find leaks by reading code: memory-growth-scan."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# memory-leak-hunt

The live hunt. Run `memory-growth-scan` first when no suspect is known: it is cheaper and often names it. Work on a local or disposable copy unless the user names another: a heap dump pauses the process and holds personal data and secrets, so keep it out of version control and delete it after.

## Steps

1. **Hold the load flat**: one fixed rate of requests or jobs. Growth under rising traffic is not a leak.
2. **Wait for the plateau.** Caches and pools fill first.
3. **Snapshot A.** Same load for minutes. **Snapshot B**, then **C**.
4. **Compare by retained size.** The leak grows from A to B and again to C. Process memory high while the live heap is flat is fragmentation, not a leak.
5. **Follow what holds it**, from a root down to the object, to the line that adds and the reference that never lets go.
6. **Fix the source**: a cap with eviction, removal with the owner, a scope that ends (`/perf-fix`).
7. **Soak again** under the same load, longer than the time it used to take to grow. It is closed only when the heap is flat and that collection has levelled off.

| Runtime | Snapshot and compare |
|---|---|
| Node | `node --heapsnapshot-signal=SIGUSR2` or `v8.writeHeapSnapshot()`, three times; Chrome DevTools "Comparison", or `memlab analyze unbound-object --snapshot-dir <dir>` |
| Python | `tracemalloc` `take_snapshot()` and `compare_to()`; `memray flamegraph --leaks <capture>`; `objgraph.show_growth()`, `show_backrefs()` |
| JVM | `jcmd <pid> GC.heap_dump <file>` into Eclipse MAT; `async-profiler` alloc mode for where |
| Go | `go tool pprof -inuse_space -base a.pb.gz b.pb.gz`; goroutine count |
| Ruby | `ObjectSpace.dump_all` compared; `derailed exec perf:objects` |
| .NET | `dotnet-gcdump collect` twice and compare |

Usual sources: a map or cache with no cap, a listener or closure never released, a global list only appended to, a timer, socket or goroutine never ended, one stray reference that keeps a whole object graph.

## Output

```
Leak hunt: <service>, <steady load>
Symptom:   memory <a> → <b> over <time>, no plateau
Grows:     <type or collection>  A <n> → B <n> → C <n>
Held by:   <root> → … → <object>; added at <path:line>, never removed
Fix:       <what>
Soak:      <n> min, same load: <a> → <b>, flat | still growing
```

## Do not
- Call it a leak from one snapshot, or name a source without what holds it.
- Offer a bigger limit or a scheduled restart as the fix.
- Call it fixed before the soak is flat.

`@performance-optimizer` or `@caching-architect` designs the bounded replacement when it is more than a cap.
