---
name: load-test
description: "Use when asked how much traffic a system can take, whether it meets its SLA at peak, or for a load, stress, spike or soak test before a launch. Designs the campaign on a production-like environment, runs it, and returns PASS or FAIL, the breaking point, what ran out first, and the headroom. One slow endpoint: profile-endpoint. Capacity on paper: capacity-planner."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# load-test

Answers two questions with real traffic: does the system meet its target at peak, and where does it break?

**Never run it against production, or a host the user has not named.** Not for every CI run: it needs a production-like environment and minutes of traffic.

## Pick the campaign

| Type | Question | Shape | Pass |
|---|---|---|---|
| Load | Does it meet the target at expected peak? | hold the target rate | p99 and errors inside the gate |
| Stress | Where past peak does it break? | ramp until the gate fails | the rate is named |
| Spike | Does it survive a sudden jump? | base to N × at once, hold, drop | back to normal in the recovery window |
| Soak | Does it get worse over hours? | a moderate rate for hours | latency, memory and connections flat |
| Breakpoint | Where does latency turn upward? | a slow ramp | the knee, and what ran out |

Before a launch run load and breakpoint: the gap is the margin.

## Run it

1. **Write the gate first**: `PASS = p99 < X ms at Y requests/s with < Z% errors`. A gate written after the numbers is no gate.
2. **Use the project's tool** (`load/`, `k6/`, `locustfile.py`, `*.jmx`, `artillery.yml`, a CI stage). It must print p95, p99 and throughput per stage.
3. **Model real traffic**: each endpoint's share, pauses between actions and the arrival pattern, from access logs.
4. **Match production**: instance size, database tier and connection limits, data volume, caches. Record it. Empty tables or a laptop describe themselves only.
5. **Send at a fixed arrival rate, not with a fixed number of users.** With fixed users a slow server slows the test, so the bad requests are never sent and p99 looks fine. Fixed rate: k6 `constant-arrival-rate` or `ramping-arrival-rate`, Gatling `constantUsersPerSec`, Artillery `arrivalRate`, `vegeta -rate`, JMeter's Throughput Shaping Timer. Locust is fixed-user unless paced; `wrk` always is.
6. **Warm up and throw that part away.** Then stages of 25, 50, 100 and 150% of the target, each long enough for a steady p99.
7. **Per stage record** p50, p95, p99, achieved rate, errors, and the server's CPU, memory, connection pool, database waits and queue depth.
8. **Watch the generator.** If its CPU or network is full, or it misses its rate, you measured the generator.
9. **Repeat.** Report the median and the spread. One run is an anecdote.

Headroom = (breaking rate − expected peak) ÷ expected peak.

## Output

```
## Load campaign: <system> · <type>
Run: <tool, version> · fixed arrival rate · <environment and how it matches production> · <mix, warm-up, stages>
Gate: <p99 < X at Y with < Z%> → PASS | FAIL
| Stage | p50 | p95 | p99 | Achieved | Errors | What was full |
Breaks at: <rate>: <what ran out>   Headroom: <n>% over peak
Next: <who fixes it>
```

## Do not
- Claim capacity without the run's settings, environment and measured percentile, or from one user in a loop.
- Certify a gate from a fixed-user run.
- Judge by an average.
- Fix the cause here. One endpoint at the knee: `profile-endpoint`. The fix: `@performance-optimizer`, or `@caching-architect` for read load. `@capacity-planner` (distributed-systems, when installed) predicts the number first; without it write `measured, unmodelled`.
