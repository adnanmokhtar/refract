---
description: "Use when asked to define an SLO or error budget for a journey: registry row, spec, generated burn-rate alerts, promtool test and runbook, all agreeing."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-slo <service> "<journey>" [--sli=availability|latency|freshness|correctness] [--period=30d]

One SLO, whole. It exists when four things agree: a row in `ai/runtime/slos.md`, a spec in the repository, the rules generated from it, and a test that shows the page fires on a fast burn
and only the ticket on a slow leak.

1. **What the user feels.** Good events ÷ valid events, from the menu in `ai/patterns/slo.md`. Never a percentile or CPU. Server errors and timeouts are bad, a caller's own mistake is not. Measure at the edge when it sees
   requests the application does not. A latency threshold is a bucket edge of its own histogram.
2. **The series exist** in code, a recording rule or a deployed exporter: `alert-rule-lint/scripts/rule-inventory.py <files> --check=selectors --inventory=<names>`. If not: `/add-metrics` first.
3. **Use the generator the repository has:** Sloth, Pyrra, OpenSLO with its partner, or the vendor's own SLO resource (then promtool does not apply, say so). None: Sloth. Generated files are never edited by hand.
4. **Target:** a promise already made, or 90 days measured and rounded down, with the source. Neither: `PROPOSED(<what would settle it>)` and the person who confirms. Never a round number because it looks right.
   **Period:** the siblings', else 30 days, and no longer than the data is kept. **Burn windows:** `/alert-design` step 2, computed for this period.
5. **Write**
   - The registry row (`sli`, `target`, `window`, `owner`, `origin`, `spec`, `alerts`): `slo-audit` in write mode writes it, never this command.
   - The spec beside its siblings, for example:

     ```yaml
     version: "prometheus/v1"
     service: "checkout"
     slos:
       - name: "place-order-availability"
         objective: 99.9
         sli:
           events:
             error_query: sum(rate(http_requests_total{job="checkout",route="/orders",code=~"5.."}[{{.window}}]))
             total_query: sum(rate(http_requests_total{job="checkout",route="/orders"}[{{.window}}]))
         alerting:
           name: CheckoutPlaceOrderBurn
           annotations: { runbook_url: "ai/runbooks/alert-checkout-place-order-burn.md" }
           page_alert: { labels: { severity: page } }
           ticket_alert: { labels: { severity: ticket } }
     ```
   - The generated rules, and `<rules folder>/tests/<slo>.test.yml`: 20 times the budget for an hour pages; 1.2 times for three days tickets and does not page. Run it before the rules exist and record that it fails.
   - The runbook, by `@incident-responder`, with a first action.
6. **Check**, each run or `NOT-RUN (<why>)`: the spec validates; regenerating gives the committed file; `slo-rule-scan/scripts/burn-check.py <rules> --spec=<spec> --registry=ai/runtime/slos.md` exits 0;
   `promtool check rules` and `test rules` pass after the recorded failure; every selector exists; the row has owner and origin; the runbook exists.

## Answer

The journey and SLI, target and where it comes from, spec, rules, alerts with windows and factors, and one line per check with its result. `Status: COMPLETE` only when every check passed; `INCOMPLETE (unverified: <check>,
<why it did not run>)` otherwise; `COMPLETE (target PROPOSED, <owner> to confirm)` when only the target waits. One line to `ai/_history.md`.
