---
description: "Fixes the findings of a cost review, or sets up budgets, spend alerts, quotas and expiry rules, one at a time, each proved offline to fire. Not for finding faults (/cost-review) or idle resources (/cost-audit)."
kind: command
pack: finops
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /cost-guardrails [--from-audit <report> | finding-id ... | --all] [--scope <account|project|service|env>]

**A guardrail counts when an offline proof shows it can fire, for every variant of its class.** A budget nobody hears and a rule on the wrong prefix exist only on paper. Rests on [`fix-bug-core.md`](../../../snippets/fix-bug-core.md) and [`proof-oracles.md`](../../../snippets/proof-oracles.md) § FinOps.

## 1. What to do

- **Fix:** take the `## What to do next` list of a `/cost-review` report, the ids given, or one fault whose place and evidence the person states. Order: MUST, SHOULD, OPTIONAL; inside a tier the widest cause first (budget or tag module, provider block, paid client wrapper, store wrapper, overlay base).
- **Install** (no report): run `guardrail-scan` first so nothing is installed twice, then add what is missing for the scope, in this order: cost shown before merge (BG-5) · limits at creation (BG-6, TG-1) · expiry (ST-1 to ST-3, preview stacks) · anomaly detection (BG-4) · budgets (BG-1 to BG-3) · a dated, owned notice for every commitment that expires (`commitment-coverage`). No `ai/finops/unit-economics.md`: say so first and point to `/cost-model`; a budget with no expectation is a guess.

Another pack's row goes to its fix command (`/infra-fix`, `/obs-fix`, `/perf-fix`, `/security-fix`, `/add-ai-feature --from-audit`); not installed: it stays open, tagged so.

## 2. Stop and ask before

- a hard limit in production: a quota, a cap that refuses, a kill switch; show what happens at the limit
- any limit value with no derivation in `ai/finops/` or an ADR
- a new expiry or a shorter retention (read the compliance document first; personal data goes to security)
- deleting anything, or a destroy job on a stack that may hold data
- retagging what exists, `default_tags` too: show how many resources change in place
- raising a limit; a new service or secret (Infracost needs a login)
- a redirect on a public route, a poll slower than the promised freshness, a region move

`askPolicy` decides how ([`ask-policy.md`](../../../snippets/ask-policy.md); its § 6 items are asked under any policy). Park that item and go on. Never run `apply`, a cloud command, a billing API, or `kubectl` with a real context: fixes are files, the deploy is the team's.

## 3. The loop, one at a time

1. **Check it is still true** ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Refuted: record why, change nothing. Unconfirmed: settle it first; a console-only control stays with the person.
2. **Make the proof fail** on today's files, for every scope, entry point, overlay, prefix and schedule of the class, and pass on the look-alike that is fine. It fails on the assertion, not the setup. **No failing proof, no fix.** An install is proved the same way: a manifest over the quota, a stack with no end date, a plan with no forecast rule must be refused.
3. **Fix the cause** the way a correct sibling does it, at the widest place.
4. **Prove it.** Every variant passes, the look-alike is unchanged, and nothing new costs money: the quota leaves room for today's requests, the cap check makes no paid call, the label change touches no selector, the expiry covers only its prefix.
5. **Run the detector again.** Still reported: the fault moved, reopen it.
6. **Sweep** the class: `N_found == N_fixed + N_explained + N_followup`.
7. Run the project's suite and `terraform validate`. One commit per finding (`fix(cost): <what ran unwatched> (<id>)`) where the repository's rules allow; otherwise leave it in the worktree and say so.

**Each limit** has its derivation beside it (`@finops-analyst` gives trailing history; or the declared expectation, the promised freshness, a compliance document), a named reader on the existing alert route, and an action other than "be aware". Limits in non-production, alerts in production.

**Not a fix:** a higher budget, a wider threshold, a silence, a skip comment, a longer interval with no derivation, a bigger disk, an edited detector, a figure "corrected" from memory.

## 4. Class and cure

Proofs V570 to V589, by class, are in [`proof-oracles.md`](../../../snippets/proof-oracles.md). The cures that are easy to get wrong:

| Class | Cure |
|---|---|
| BG-1, BG-3 | in the shared module, on the team's existing route; DigitalOcean: the runbook names the alert, its limit and how to read it back |
| BG-2 | the forecast rule **beside** the actual one |
| BG-5 | an estimate step on the same paths and triggers (ask); unsupported provider: `N/A`, written down |
| BG-6 | quota **and** limit range; an end date and a destroy job; off-hours schedule |
| TG-3 | a `labels` transformer with `includeTemplates: true`, `includeSelectors: false`; never `commonLabels`, it rewrites selectors |
| PS-1, PS-2 | the month's total read before the call in the one wrapper, an alert at the cap; units by provider, tenant and feature, billed failures too |
| PS-3 | written in the runbook; its error is final |
| FQ-1 | webhook with a slow check; a cheap "anything new?" first; once per fleet |
| FQ-2 | wait up to 20 s in every receive and on the queue |
| ST-1, ST-3 | an expiry on that prefix or a delete that runs (window: ask); small indexed deletes in a registered job, or partition drops |
| EG-1, EG-2 | the CDN host from the deployed env; authorise, then redirect to a short signed URL |

## 5. Output

```
## /cost-guardrails: 2 closed · 1 armed · 1 waiting · 1 escalated
| Finding or guardrail | Class | Limit (derivation) | Reader, action | Proof (file) | Result | State | RE-DETECT |
Coverage: before merge y/n · creation limits n · expiry n · anomaly n · budgets n · commitments n of n
Silences: n active, n with no end
Escalated: <id>: <the decision, whose it is>
Status: COMPLETE | INCOMPLETE: <what is left>
```

State: `closed <sha>`, `waiting (not committed)`, `ARMED` (as code, and its proof refuses the bad case), `CONSOLE (recorded)` (written in the runbook; never counted as armed), `UNPROVEN` (not coverage), `NOISE` (fires more than anyone reads: retune or remove). `observed` only when the person saw it fire.

Installed guardrails go to `ai/finops/guardrails.md`: scope, limit, derivation, reader, action, proof, last reviewed, and every silence with its end. Fixes are marked in the report; one line in `ai/dynamic/changelog.md`. COMPLETE needs every MUST item closed or escalated and every installed row `ARMED` or `CONSOLE`. A class seen in two audits gets a CI check.

End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): what is open, each with its check or its decision; apply through the team's own deploy; run `/cost-review` again.
