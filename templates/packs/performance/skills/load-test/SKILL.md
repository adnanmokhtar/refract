---
name: load-test
description: "Finds how much traffic a system can take and what runs out first: designs and runs a load, stress, spike, soak or breakpoint campaign against a written gate, PASS or FAIL. One slow endpoint: profile-endpoint. Capacity on paper: capacity-planner."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# load-test

Does the system meet its target at peak, and where does it break?

**Never run it against production, or a host the user has not named.** Not for every CI run: it needs a production-like environment and minutes of traffic.

## Pick the campaign

| Type | Shape | Pass |
|---|---|---|
| Load | hold the expected peak | p99 and errors inside the gate |
| Stress | ramp until the gate fails | the rate is named |
| Spike | base to N × at once, hold, drop | back to normal in the recovery window |
| Soak | a moderate rate for hours | latency, memory and connections flat |
| Breakpoint | a slow ramp | the knee, and what ran out |

Before a launch run load and breakpoint: the gap is the margin. Headroom = (breaking rate − expected peak) ÷ expected peak.

## Run it

1. **Write the gate first**: `PASS = p99 < X ms at Y requests/s with < Z% errors`. A gate written after the numbers is no gate.
2. **Use the project's tool** (`load/`, `k6/`, `locustfile.py`, `*.jmx`, `artillery.yml`, a CI stage).
3. **Model real traffic from access logs, on production's shape**: endpoint shares, pauses, arrival pattern; instance size, database tier and connection limits, data volume, caches. Record how it differs. Empty tables or a laptop describe themselves only.
4. **Send at a fixed arrival rate, not with a fixed number of users.** With fixed users a slow server slows the test, so the bad requests are never sent and p99 looks fine; no gate is certified from such a run. Fixed rate: k6 `constant-arrival-rate` or `ramping-arrival-rate`, Gatling `constantUsersPerSec`, Artillery `arrivalRate`, `vegeta -rate`, JMeter's Throughput Shaping Timer. Locust is fixed-user unless paced; `wrk` always is.
5. **Warm up and throw that part away.** Then stages of 25, 50, 100 and 150% of the target, each long enough for a steady p99.
6. **Per stage record** p50, p95, p99, achieved rate, errors, and the server's CPU, memory, connection pool, database waits and queue depth. Never judge by an average.
7. **Watch the generator.** If its CPU or network is full, or it misses its rate, you measured the generator.
8. **Repeat.** Report the median and the spread.

Do not fix the cause here. One endpoint at the knee: `profile-endpoint`. The fix: `@performance-optimizer`, or `@caching-architect` for read load. `@capacity-planner` (distributed-systems, when installed) predicts the number first; without it write `measured, unmodelled`.

## Output

```
## Load campaign: <system> · <type>
Run: <tool, version> · fixed arrival rate · <environment and how it matches production> · <mix, warm-up, stages>
Gate: <p99 < X at Y with < Z%> → PASS | FAIL
| Stage | p50 | p95 | p99 | Achieved | Errors | What was full |
Breaks at: <rate>: <what ran out>   Headroom: <n>% over peak
Next: <who fixes it>
```
