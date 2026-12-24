# Precedents: FinOps (budgets, allocation, paid APIs, schedules, storage, egress, prices)

The verifier opens this for a cost candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § FinOps. A match clears the candidate unless the **Flips** evidence is shown with a `file:line`, a plan value or a bill row.
Numbers are stable. FinOps prices other packs' rows (NAT, log retention, cardinality, LLM caps) and never detects them again.

## The claim, restated

> Under **[a month of traffic, a retry storm, a forgotten stack]**, **[scope, prefix, schedule or call at file:line]** accrues **[quantity × unit, with its price key]**
> without **[a budget with a live recipient, an owner tag, a cap, an expiry, a CDN host]**, priced by **[a bill row or a page fetched this run, else `unpriced`]**.

**A missing guardrail** can be proved from files. **Money lost** needs a bill or a utilisation series. A `$` never comes from memory, a runbook or a list price.
First: is it deployed, and does the bill grow with calls, GB or hours, or is it a fixed size?

## Cost shape

1. **Polling or growth on a fixed-price resource is contention, not money.** Flips: it autoscales, or bills per request or GB.
2. **Standby capacity is bought on purpose.** Flips: no recovery objective names it. 3. **Compliance retention is a floor** (card data: 12 months of audit logs, 3 at hand). Flips: out of scope, or longer for no reason.
4. **Downsizing under a commitment can raise the bill.** Flips: none active. 5. **A production floor** is a purchase; an always-on non-production one is the finding.
6. **Written temporary sizing** is accepted. Flips: its exit has passed. 7. **"Unused" is not "unneeded":** right-sizing needs 14 days of utilisation. 8. **Prices in runbooks are claims,** not sources.

## Guardrails and allocation

9. **A budget in another account, cited,** clears. Flips: another scope or recipient. 10. **DigitalOcean spend alerts are set in the console only:** no runbook line is Unconfirmed, not a finding.
11. **Inhibit rules** are not suppressions. Flips: no equal labels, or a silence of 8760 h. 12. **Local and same-job stacks** are not cloud spend. Flips: no destroy step.
13. **One product alone in its account** is its own unit. Flips: two owners. 14. **Tax, credits, support** cannot be tagged.

## Paid spend and schedules

15. **A provider spend cap read back** clears. From files alone: Unconfirmed. Flips: above the budget, or the code retries the refusal. 16. **Credits per tenant are not an organisation cap.**
17. **A minute cron over a flat-rate store** is fine. Flips: it calls a per-call API each tick, or runs once per replica. 18. **A long poll is the sleep.** Flips: wait 0, or an error branch with no backoff.

## Storage and egress

19. **A lifecycle rule recorded with its read-back** clears, for its prefix only. 20. **Uploads and invoices** are the record: ask. Flips: exports, thumbnails, temp files. 21. **Ledgers kept by law** are fine.
22. **Small private downloads through the app** are low; public media on the origin is the fault. 23. **A public host in links and mail** is fine. Flips: a service calls its sibling through it. 24. **A region in a commented example** is nothing.

## Prices and tools

25. **A list price is never a saving.** 26. **Infracost needs a login,** prices no DigitalOcean or Kubernetes, and shows 0 for usage. 27. **OpenCost, KRR, Goldilocks need a live cluster:** else NOT-RUN.
28. **Trivy calls home** unless `--disable-telemetry --skip-version-check`. 29. **Compliance rules that raise cost** are not cost findings. 30. **Read FOCUS column names from the export's header.**

## From a real repository

31. **Find paid services by configured base URL,** not only by SDK or host. 32. **70 schedules on a flat-rate database** are one Hardening row; read only those that reach a paid API.
33. **One lifecycle rule covered backups, not exports:** check each prefix. 34. **Create commands in a runbook are the infrastructure code.** 35. **Files streamed after a per-request check** are low.

## Do not dismiss with

"We'll clean it up later" (no owner, no expiry) · "it is behind the CDN" (which host does the URL builder return?) · "the budget exists" (who reads it?) · "the tags are on the Deployment" (tools read the pod) · "only the dev cluster".
