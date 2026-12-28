---
name: alert-rule-lint
description: "Use when asked to check alerts, why a page never came, or why on-call gets too many: rules that never fire or load, no runbook, windows shorter than the scrape, pages routed nowhere, no-data read as healthy; and, from the paging history, dead, noisy or ownerless alerts."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: alert-rule-lint

Find the alert rules that can never fire, fire for nothing, or reach nobody. One row per rule, never one per file. Read-only.

Two halves. What the **files** show is §1 to §9, below. What the alerts **did** (dead, noisy, orphan, cause paged, burn gap) is §10 to §14, and needs the fire and paging
history: [`references/alert-history.md`](references/alert-history.md). Do the files first; the second half reads those rows.

## Run it

`bash <this skill's folder>/scripts/alert-rule-lint.sh [root]` from the repository root. It lists the rule files, the server's version, the scrape
intervals, the metric names in code and the route tree, then reads every rule with
[`rule-inventory.py`](scripts/rule-inventory.py) and prints section, code, severity and what is wrong. It guesses the server
files; name them yourself when there are several: `PROM_CONFIG`, `PROM_CR`, `AM_CONFIG`, `PROM_MAJOR`. `NOT-RUN` means that
class was not looked at.

Then `bash …/scripts/rule-tools.sh <the copies folder it printed>`: promtool, pint (with [`pint.hcl`](scripts/pint.hcl)) and amtool on
copies. A missing tool prints `NOT-RUN`: say so, never "clean". Never point `mimirtool` or `lokitool` at the project, they rewrite files.

Without Bash, or with few rules: read every rule file, the scrape config, the route tree and the metric registrations whole, and
put the questions below to **each rule in turn**.

## A row is a finding when all four hold

1. Production loads the file (section 4 is the exception: not loaded is the finding).
2. The rule means to page or ticket a person, and no comment or ADR explains the shape.
3. It breaks on the server version that is deployed. Version unread: the row stays unconfirmed.
4. promtool, amtool or two places in the files show it.

A generated rule (Sloth, Pyrra) is fixed at its spec, one row per generator.

## The classes

**§1 `for`** (medium). A page with no `for` fires on one bad sample; `for` of 30 minutes or more comes too late. Safe: a Watchdog, a multi-window burn alert (its short
window confirms), a stale batch alert that waits two cycles or more.

**§2 Labels and annotations** (medium). A page with no severity, runbook or summary; a runbook link that names no such page; a template that prints a label the
expression dropped with `by (...)`. High: `$value` inside `labels`, every value is a new alert and `for` never completes.

**§3 The expression does not say what the name says** (medium). A raw counter compared; `rate(sum(...))`; `histogram_quantile` over a sum that dropped `le`;
`irate` in a page; `increase(...) == N`; no comparison at all.

**§4 Never fires** (high). The metric or label value exists in no code, exporter or recording rule: look for the near name (a missing
plural, another unit, a renamed label). The file is outside every `rule_files` glob, or the resource's labels miss the operator's `ruleSelector`:
that is a fact from the files. An unknown metric stays unconfirmed until `count(<selector>)` on the server is empty.

**§5 Window and version** (high when the result is always empty). The range is under twice the scrape interval of **that job**; Prometheus 3 with an integer
`le="1"`, `[5m:5m]` or `holt_winters`. Two to four times the interval is hardening.

**§6 Silent when everything is down** (medium). An error ratio with no sibling for zero traffic (0/0 never compares true); `absent()` with no
`for`, or with a regex, so one survivor hides the rest; no always-firing Watchdog sent to a check outside the cluster.

**§7 Pages about causes** (medium). CPU or memory pages with no user symptom; latency on the mean; one page per instance; no ticket tier. Safe:
a cause that is certain and near (disk full by prediction, certificate expiry, lost quorum), or a cause that only opens a ticket.

**§8 Routing** (high when a page is lost). Take the labels each rule really emits and walk the route tree: do they reach a receiver with
a real target, or a null or dev one? `inhibit_rules` with an `equal` label no rule emits, or that hides a page behind a ticket.
Timers: `group_wait` up to 5 minutes, `repeat_interval` 30 minutes or more for a pager. Deprecated `match` is low.

**§9 Vendor monitors** (medium; high on a page). Grafana `noDataState` or `execErrState` set to OK; a Datadog traffic monitor
that ignores no data, or a message with no `@` handle; New Relic with no `expiration_duration`, or `fill_option` last value on a loss-of-signal
condition; Honeycomb with no recipients.

## Not graded here

Burn factors and SLO budgets: `slo-rule-scan`. A metric nobody reads: `metric-hygiene-scan` §6. A monitor that is not selected: `telemetry-config-scan` §7.

## Prove it

A promtool test on a copy, on the server's major: a sustained breach must fire, a one-sample blip must not. For §6, stop
the traffic in the test. For §8, `amtool config routes test --verify.receivers=<name>`. The test fails on the rule as it is.
Made-up series never prove that the metric exists. Recipes: search `V203` to `V206` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md).

A fix never raises `for` to make noise go away, demotes or deletes a page, disables a check, or routes to nothing.
`bash …/scripts/silencing-check.sh <commit before the fix>` prints every line of the diff that makes an alert quieter.

## Output

One line per rule at fault, then one line per class, all nine, and `history: <the table | NO-DATA(<source>)>` for the second half:

```
deploy/rules/api.yml:42 QueueStuck [report-with-fix] high §4 AL-22: the file matches no rule_files glob, so it never loads.
  Fix: move it under rules/*.yml. Proof: V203, promtool check config lists no such file.
Class coverage: Prometheus 3 (compose) · §1 checked (35 rules, 2 findings) · §8 checked (12 label sets, 1) · amtool NOT-RUN
```

`[report-flagged]`: one link is unproven, and the line names it and the query or test that settles it. A high finding is
confirmed only by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md));
alone, take a second pass and mark it `self-verified`.
