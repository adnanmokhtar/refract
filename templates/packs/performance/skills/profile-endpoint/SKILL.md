---
name: profile-endpoint
description: "Use when one endpoint, job or consumer is slow and you need to see where its time goes before changing it. Loads it at a fixed rate, runs the runtime's profiler, reads the slow queries, and reports measured shares with the commands that made them. Whole-system capacity: load-test."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# profile-endpoint

Measures where the time goes. It ranks; it does not prove that a fault exists. A hot line is a candidate for the skill that owns its class (`request-path-scan`, `memory-growth-scan`, database `n-plus-one-scan`).

## Before
- Start the service as production does: release build, `NODE_ENV=production`, no watch mode, no debugger, the same worker count.
- Data shaped like production's. If the query plan differs from production's, the profile describes another database.
- The load generator runs elsewhere, or on cores the server does not use; keep its CPU under 80%.
- `mkdir -p prof`, kept out of version control. A database you may reset: never a production primary without the user's word.

## Steps
1. Reset the database statistics.
2. Warm up for 30 s at the target rate; throw it away.
3. **Baseline**: 60 s at a fixed arrival rate, three times, nothing changed. The spread of the three p95s is the noise: a later difference inside it is `NO-CHANGE`. Take the rate from production traffic or the target.
4. **Profile** a fourth run at the same rate.
5. Read the queries. `calls ÷ completed requests` is queries per request; one that grows with page size is an N+1 candidate (test it at two sizes).
6. Turn extra logging off.

The commands for load, each runtime's profiler and each database are in [runtimes](references/runtimes.md): open it and take your rows. A tool that is absent is `NOT-RUN (<tool> not installed; to enable: <command>)`.

## Output

```
Endpoint: <method path>    build: <release, env, processes>
Load:     <tool and exact flags> · target <n>/s, achieved <n>/s · generator CPU <n>%
Baseline: p50 <a/b/c> ms · p95 <a/b/c> ms (noise ±<n>) · p99 <n> ms · errors <n>
Profile:  <tool, samples> → <file>
  <n>%  <function> <path:line>      (measured, sampling)
Database: <n> requests · <query> <calls> → <n> per request, mean <n> ms
Lanes:    load RAN · profiler RAN · database SKIPPED (<why>)
Next:     <candidate> → <skill>, with the test that would prove it
```

Every number is copied from a file or output in the run. A lane that did not run leaves its claims unmeasured: say which.

## Do not
- Report p50, p95 or p99 without the command and its output, or a share without the profile file and its sample count.
- Claim latency from a fixed-user run: `-c` connections is not a rate.
- Average p99 across runs or pods, or compare a laptop with a production dashboard.
- Call lower latency a win when errors rose or answers shrank.
- Mix modes: CPU profiles hide waiting; wall-clock ones show it. Say which.
- Propose an index without the captured query; hand it to `/optimize-query` (database, when installed), else leave it unconfirmed with the `EXPLAIN (ANALYZE, BUFFERS)` to run.

## Baseline registration

A hot path stays guarded once registered in `.claude/baselines/main/manifest.json` as kind `performance`:

```bash
bash .claude/scripts/baseline-capture.sh register --id=perf-orders-list-p95 --kind=performance \
  --engine=performance/profile-endpoint --scope='src/orders/**,src/db/**' \
  --command='bash scripts/perf/bench-orders-list.sh' --harness=scripts/perf/bench-orders-list.sh \
  --artifact=.claude/baselines/main/perf-orders-list-p95.samples.json --compare=perf --unit=ms --cadence=nightly
```

- The command prints **one** latency number per run, p50 or p95, from its own checkout. It is committed, not under `prof/`, because gate G4 also runs it at the base commit.
- **Gate G4** (`behavior-diff.py --gate=G4`, through `perf-compare.py`) takes its runs and threshold from `THR-PERF-REGRESSION`. The three-run noise above is not its sample. `TOO-NOISY`, `INSUFFICIENT-RUNS` and `SUSPECTED-REGRESSION` are UNVERIFIED, never a pass.
- A G4 `REGRESSION` needs a human waiver (`THR-WAIVER`). Recording the samples again needs an acceptance criterion that names the id, or `test-integrity.py` fails it.
