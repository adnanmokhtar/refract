---
name: profiling
description: 'Pattern: Continuous Production Profiling (the 4th signal)'
kind: ai-pattern
pack: observability
---

# Pattern: Continuous Production Profiling

> **Hard rule:** a service with real load runs a sampling profiler all the time, within a stated overhead (a few percent of CPU at most), and a slow span leads to the profile of that moment. "It is CPU" without a flame graph is a guess.

**Use it** when traces end at "this span took 400 ms" with no reason, when CPU or memory drives the bill, or when a leak shows only in production. **Not** for a small service where a profile taken by hand is enough: that is the performance pack's `/profile-perf`. The difference: that one is attached because something is slow; this one was already running.

## What each profile shows

| Profile | Finds |
|---|---|
| CPU | hot functions, a regex per call, repeated JSON work |
| Heap in use | leaks, caches with no limit |
| Allocations | pressure on the garbage collector while the heap looks flat |
| Lock, off-CPU | waiting on locks or I/O |

**Reading a flame graph:** width is the share of samples, not time from left to right. Look for a wide frame whose children are narrow: that is the line to fix. No wide frame means the cost is spread, which is another kind of fix.

## Choosing one

- **eBPF agent** (Parca, Pyroscope, Grafana Alloy, Polar Signals): every process, no code change, about 1% CPU. The default.
- **In-process SDK:** when the agent cannot name the frames (interpreted or JIT code).
- The OpenTelemetry profiles signal is still alpha: check `opentelemetry.io/status` for your language before planning on it.

```yaml
# state the budget beside the rate, then measure it
sampling_rate_hz: 19        # budget: 1% CPU, checked against the same load without the agent
labels: { service.name: checkout, deployment.environment.name: production }
```

**Join it to traces:** the same `service.name` and `deployment.environment.name` on both, and an exemplar on the latency histogram: alert, then trace, then profile. Symbols must be available, or the graph shows addresses.

A fix taken from a profile names the frame (`file:line`) and the time range, and is measured again after.
