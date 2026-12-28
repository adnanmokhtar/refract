# Hunting a leak in a running process

Open it when memory keeps climbing under steady load and the code reading named no suspect, or to prove a fix. Work on a local or disposable copy unless the user names another: a heap dump
pauses the process and holds personal data and secrets, so keep it out of version control and delete it after.

1. **Hold the load flat**: one fixed rate of requests or jobs. Growth under rising traffic is not a leak.
2. **Wait for the plateau.** Caches and pools fill first.
3. **Snapshots A, B and C**, minutes apart under the same load. The leak grows from A to B **and again** to C, by retained size. Process memory high while the live heap is flat is
   fragmentation, not a leak.
4. **Follow what holds it**, from a root down to the object, to the line that adds and the reference that never lets go.
5. **Fix the source** (`/perf-fix`), then **soak again**, same load, longer than the time it used to take to grow. Closed only when the heap is flat.

| Runtime | Snapshot and compare |
|---|---|
| Node | `node --heapsnapshot-signal=SIGUSR2` or `v8.writeHeapSnapshot()`; Chrome DevTools "Comparison", or `memlab analyze unbound-object --snapshot-dir <dir>` |
| Python | `tracemalloc` `take_snapshot()` and `compare_to()`; `memray flamegraph --leaks <capture>`; `objgraph.show_growth()`, `show_backrefs()` |
| JVM | `jcmd <pid> GC.heap_dump <file>` into Eclipse MAT; `async-profiler` alloc mode for where |
| Go | `go tool pprof -inuse_space -base a.pb.gz b.pb.gz`; goroutine count |
| Ruby | `ObjectSpace.dump_all` compared; `derailed exec perf:objects` |
| .NET | `dotnet-gcdump collect` twice and compare |

```
Leak hunt: <service>, <steady load>
Symptom:   memory <a> → <b> over <time>, no plateau
Grows:     <type or collection>  A <n> → B <n> → C <n>
Held by:   <root> → … → <object>; added at <path:line>, never removed
Soak:      <n> min, same load, after the fix: <a> → <b>, flat | still growing
```
