# Proof oracles: timing, for a claim about cost

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

## The core rule: existence by invariant, cost by statistics

**That a defect exists is proved by a number that does not move between runs**: the query count at two sizes, allocations per
operation, a call or render count, bundle bytes, an `EXPLAIN` plan, the time **ratio** at N and 10N (about 10× is linear, about
100× is quadratic). One run per side is enough. That proof makes a Finding (`../precedents/performance.md` § 2); a cost number only
ranks it.

**What it costs is proved by comparing timings**, and only when the claim is about cost: the same harness, data, machine and tool
version on both sides, under the rules below.

## Noise band rules for timing oracles

1. **Prefer a count.** Queries, calls, allocations, in-flight peak, sockets and bytes are exact.
2. **Separate pass from fail by a factor, not a percentage.** Mock at L ≥ 50 ms and assert `< 2L` where the failure is about `3L`.
   Use fake timers where the runtime allows.
3. **Measure the noise first.** Run the unchanged baseline at least three times; the spread is the band. A change inside it is
   `NO-CHANGE`.
4. **Warm up, then at least 10 runs per side, never fewer than 5, interleaved (ABAB)**, so drift lands on both sides.
5. **Decide with an interval.** Mann-Whitney U or Welch: the 95% interval of the shift excludes zero **and** the effect is above
   the band and a floor of 1 to 2%. Never re-run until it turns significant.
6. **Run timing tests alone and in series** (`--runInBand`, `-p 1`, no `pytest-xdist`). Shared CI is too noisy for a 2% gate
   (about 45% false alarms): gate it on counts.
7. **Compare with a control, not an absolute.** Event-loop delay and heap are judged against the control in the same run.
8. **A flaky timing test is not a proof.** Turn it into a count, or record the candidate as Unconfirmed with the measurement that
   would settle it.
9. **Label every number:** `measured` with the harness, run count and interval, or `ESTIMATED` with the model written out. A number
   with no label is deleted.

Go: `go test -bench -count=3` can never reach significance. Build both binaries, run each `-test.count=1` ten times interleaved,
compare with `benchstat`; its `~` means no change. k6 is AGPL-3.0: run it as a tool, never copy its code. Lighthouse CI 0.15.1
bundles Lighthouse 12, so its assertions use the Lighthouse 12 audit ids.

## Evidence block

One per finding and per fix. A performance claim without it is not reported.

```text
oracle:     <run-invariant metric> before→after   e.g. queries/request 41→3 at N=40 (3→3 at N=2)
claim:      <metric> <direction> by Δ=<x%> [95% CI lo..hi], p=<p> (<test>), n=<a>/<b>, CV_base=<c%>   (cost claims only)
harness:    <tool@version> <exact command>; interleaved=<how>; warm-up=<…>
env:        <runner or device, CPU>, dataset=<name + size>, cache=<warm|cold>, build=<release>
guardrails: <metric before→after, each within the noise band>
verdict:    proven (oracle) | improvement | regression | within noise ±<band> | Unconfirmed (probe: <exact command>)
```
