---
name: alert-rule-lint
description: "Checks alert rules and routing: why a page never came, or why on-call gets too many. Rules that never load or fire, no runbook, pages sent nowhere, no-data read as healthy. Not burn-rate sums (slo-rule-scan) or writing alerts (/alert-design)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: alert-rule-lint

Find the alert rules that can never fire, fire for nothing, or reach nobody. One row per rule, never one per file. Read-only.

§1 to §9 is what the **files** show; do it first. §10 to §14 is what the alerts **did** (dead, noisy, orphan, cause paged, burn gap): [`references/alert-history.md`](references/alert-history.md).

**Few rules: read every rule file, the scrape config, the route tree and the metric registrations whole, and put each class to each rule in turn.** More: `bash <this skill's folder>/scripts/alert-rule-lint.sh [root]` from the repository root; [`rule-inventory.py`](scripts/rule-inventory.py) prints section, code and severity per rule. With several servers set `PROM_CONFIG`, `PROM_CR`, `AM_CONFIG`, `PROM_MAJOR`. Then `bash …/scripts/rule-tools.sh <the copies folder it printed>`: promtool, pint ([`pint.hcl`](scripts/pint.hcl)) and amtool on copies. `NOT-RUN` was not looked at, never "clean". `mimirtool` and `lokitool` rewrite files: never in the project.

It must break on the **deployed** server version; unread → unconfirmed. A generated rule (Sloth, Pyrra) is one row, fixed at its spec.

## Classes (the number is the §)

1. **`for`** (medium): none on a page, or 30 minutes and more. A multi-window burn alert needs none.
2. **Labels and annotations** (medium): a runbook link naming no page; a template printing a label that `by (...)` dropped. **High: `$value` inside `labels`**: every value is a new alert, so `for` never completes.
3. **The expression does not say what the name says** (medium): raw counter, `rate(sum(...))`, `le` dropped, `irate`, `increase(...) == N`, no comparison.
4. **Never fires** (high): a metric or label value that exists nowhere: look for the near name (plural, unit, rename). A file outside every `rule_files` glob, or a resource the operator's `ruleSelector` misses. An unknown metric stays unconfirmed until `count(<selector>)` on the server is empty.
5. **Window and version** (high when always empty): a range under twice **that job's** scrape interval; on Prometheus 3 `le="1"`, `[5m:5m]`, `holt_winters`. Two to four times is hardening.
6. **Silent when everything is down** (medium): a ratio with no zero-traffic sibling (0/0 never compares true); `absent()` with no `for`, or with a regex, so one survivor hides the rest; no always-firing Watchdog to a check outside the cluster.
7. **Pages about causes** (medium), latency on the mean, one page per instance, no ticket tier. Certain and near is right: disk full by prediction, certificate, quorum.
8. **Routing** (high when a page is lost): walk the tree with the labels each rule **really emits**. A null or dev receiver, an `inhibit_rules` `equal` label no rule emits, a page hidden behind a ticket. `group_wait` over 5 minutes, `repeat_interval` under 30 on a pager.
9. **Vendor monitors** (medium; high on a page): Grafana `noDataState` or `execErrState` OK; Datadog with no-data ignored on a traffic monitor, or no `@` handle; New Relic with no `expiration_duration`, or `fill_option` last value; Honeycomb with no recipients.

Not here: burn factors → `slo-rule-scan`; a metric nobody reads → `metric-hygiene-scan` §6; a monitor not selected → `telemetry-config-scan` §7.

## Prove it

`V203` to `V206` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): a promtool test on a copy, on the server's major, where a breach fires and a blip does not. Made-up series never prove that the metric exists.

A fix never raises `for` to quiet noise, demotes or deletes a page, disables a check, or routes to nothing: `bash …/scripts/silencing-check.sh <commit before the fix>` prints every line that makes an alert quieter.

## Output

One line per rule at fault, one per class, all nine, and `history: <the table | NO-DATA(<source>)>`:

```
deploy/rules/api.yml:42 QueueStuck [report-with-fix] high §4 AL-22: the file matches no rule_files glob, so it never loads.
  Fix: move it under rules/*.yml. Proof: V203, promtool check config lists no such file.
Class coverage: Prometheus 3 (compose) · §1 checked (35 rules, 2 findings) · §8 checked (12 label sets, 1) · amtool NOT-RUN
```

`[report-flagged]` names the unproven link and what settles it. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
