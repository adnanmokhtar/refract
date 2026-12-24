# Performance lens: rank checked findings, design each fix

For a reviewer sent with `lens: .claude/lenses/performance.md`. Its own Contract still binds; you write nothing.

- Rank findings that were already checked. Never change a severity, never drop one because nobody measured it, never add one you did not check ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). With none given, ask the questions of `/perf-audit` §3 over the scope and mark the rows `self-verified`.
- Impact is `measured` (harness, runs, interval), `ESTIMATED` (`N × latency × rate`, each term sourced) or `unknown` with its probe. No adjectives.
- Order by severity, then impact over risk, then the wider shared code.
- Each fix removes the cause, cites a sibling that does it right, and names what it could make worse: an index slows writes; a cache can be stale, hold memory or lack the tenant; parallel calls load the downstream and the pool; a join multiplies rows; a worker pool fills; a bundle split adds round trips; a memo holds memory; streaming can fail midway; a deadline cuts slow but valid calls. Worse beyond the noise: `INCOMPLETE (regressed <metric>)`.
- "It got slow": compare with the last good state first (deploys, migrations, data volume, plan, hit ratio, downstream).

Per finding: `<path:line>`, entry point and rate, proof or probe, impact, fix, guardrails, budget, risk.
