---
name: check-business-coverage
description: "Finds what people can start but not undo, resend, follow or leave: no cancel, an undo on no screen, an expired link with no way on, no unsubscribe, no account deletion or data export. Use before launch, or when asked whether a feature is finished."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: check-business-coverage

Right when every action a person can take has its way back, its end and its next step after an error, on a screen that person has.

**Run** from the repo root: `OUT=<folder outside the repo> bash <this skill's folder>/scripts/check-business-coverage.sh <server root>... --web=<client root>`. Group N feeds §N; a hit is a candidate. Exit 3 and `BLOCKED` mean not searched, never "none found". It writes `$OUT/routes.tsv`, using the product or backend pack's route reader when installed; `scripts/pair-routes.py` then makes `pairs.txt` (no undo seen) and `apionly.txt` (undo no screen calls). Routes it could not read: pair them by hand, one controller at a time, and say so.

Up to about 60 files, or no Bash: read them whole and make the table yourself: resource · action and its line · who can take it · undo route · screen that offers it. Declared cycles and roles come from `ai/business-flows.md` and `ai/users-and-personas.md`; absent, say so. Accounts, subscriptions, payments and invites first.

| § | Class | Question |
|---|---|---|
| 1 | CY-1 high | Is there a create, invite, subscribe, connect, share or start with no undo, under any name (archive, close, void, a flag on PATCH)? |
| 2 | CY-2 high | Does the undo exist but on no screen of the person who took the action? A mobile, admin or generated client may be the caller. |
| 3 | CY-3 medium | Is there a send (invite, code, receipt) with no rate-limited resend, or a job with no status and no notice at its end? |
| 4 | CY-4 high | Does marketing mail lack `List-Unsubscribe` or `List-Unsubscribe-Post: List-Unsubscribe=One-Click` (RFC 8058), or a POST address that works signed out? |
| 5 | CY-5 high | Can a person not delete the account, or not take the data in a machine-readable form, themselves or by a request with a time limit? Cite GDPR Art. 17 and 20 when the EU is served; country unknown: Unconfirmed. |
| 6 | CY-6 medium | Does an expired or used link, or a declined card, leave no next step? |

A Django `ModelViewSet` gives create *and* destroy unless `http_method_names` or the mixins drop one; in Rails and Laravel the `only` list of `resources` says which half exists. The Stripe Customer Portal or a store's subscription page is an undo when the app links to it. Some mail services add `List-Unsubscribe` themselves: read their docs or a captured message.

## Prove, report

- "No undo" needs its search written down: routes under the resource, client folders, settings and account screens. Each pair carries the path that makes it true, or `MISSING (searched …)`, `PARTIAL (why)`, `NOT WALKED (why)`.
- **Refute** every row by [`refute-before-report.md`](../../../../snippets/refute-before-report.md) (§ 8: who does it) and the settled cases in [`precedents/business.md`](../../../../snippets/precedents/business.md). Its proof is the heading that names its § in [`proof-oracles/`](../../../../snippets/proof-oracles.md) (grep `check-business-coverage`). Walk only with `--live=<url>`, never production, with test accounts (`@business-auditor` does it); without it a walk row stays in the count as `NOT WALKED (no --live)`. Critical only with the law or policy named, and where it applies.
- **Per finding:** the action's `file:line` · §, `BIZ-` id, severity · who can take it · where the undo was searched · the fix in the project's own routes and screens. End with the counts and **every** § as `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.
- **Routed, not graded:** a screen's own states (ui-ux `ui-state-scan`); deletion inside a mobile app (mobile `store-compliance-scan`); routes nobody calls (product `feature-surface-scan`); who may cancel or refund (security). In this pack: whether the state may move back `lifecycle-scan`, records a deletion must keep `ledger-scan` §8.
- What is irrevocable, who owns an undo and a deletion time limit are the owner's decisions: name them and stop.
