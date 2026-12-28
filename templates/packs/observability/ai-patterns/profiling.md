---
name: profiling
description: 'Pattern: Continuous Production Profiling (the 4th signal)'
kind: ai-pattern
pack: observability
---

# Pattern: Continuous Production Profiling

> **Hard rule:** a service with real load runs a sampling profiler all the time, within a stated overhead (a few percent of CPU at most), and a slow span leads to the profile of that moment. "It is CPU" without a flame graph is a guess.

For traces that end at "this span took 400 ms" with no reason, a bill driven by CPU or memory, or a leak that shows only in production. A profile taken by hand because something is slow is the performance pack's `/profile-perf`.

- **eBPF agent** (Parca, Pyroscope, Grafana Alloy, Polar Signals): every process, no code change, about 1% CPU. The default. An in-process SDK when the agent cannot name the frames (interpreted or JIT code).
- The OpenTelemetry profiles signal is still alpha: check `opentelemetry.io/status` for your language before planning on it.
- State the budget beside the rate, then measure it against the same load without the agent.
- **Join it to traces:** the same `service.name` and `deployment.environment.name` on both, and an exemplar on the latency histogram: alert, then trace, then profile. Symbols must be available, or the graph shows addresses.
- An allocation profile finds garbage-collector pressure while the heap looks flat; a lock or off-CPU one finds waiting that a CPU profile cannot show. No wide frame means the cost is spread, which is another kind of fix.

A fix taken from a profile names the frame (`file:line`) and the time range, and is measured again after.
