---
description: "Closes the findings of /audit-requirements --repo one by one: a test that fails first, a fix at the shared cause, the detector again. Asks before it changes what a plan gives, a price or a tracking plan. Not for finding faults."
kind: command
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /product-fix [audit-report-path | finding-id ... | --all]

A finding is closed when the check that proved it fails before the fix and passes after it, for every form of the same fault, and the harmless look-alike beside it still behaves as before.

**Never invent a product fact.** A missing baseline, owner, rollback record or price stays missing until the person who owns it says it in this session; then write it and quote them.

## 1. What to fix

The `## What to do next` of the report named, or of the newest `ai/audits/<date>-product.md`; finding ids in it; or one finding the user states with both ends, its class and its evidence. None: stop and name `/audit-requirements --repo`. Never scan for your own list. `git status --porcelain` must be empty, or the user says which changes are theirs. Then `FIX_BASE=$(git rev-parse HEAD)`.

**Sent on, not touched** (when that pack is installed; else `owner pack <x> not installed, not closed here`): personal data in events, consent and server enforcement to `/security-fix`; flags to `/devops-fix`; screen states, copy and routing behaviour to `/frontend-fix`; alerts and SLOs to `/obs-fix`. Requirement wording goes back to the spec's author. Never built: `/roadmap --build`, `/add-feature`.

**Order:** MUST FIX, SHOULD FIX, OPTIONAL. Inside each, shared parts first: the client wrapper, the route prefix, the tracking wrapper, the plan map, the catalog.

## 2. Ask before these

Asked or parked as `askPolicy` says; what [`ask-policy.md`](../../../snippets/ask-policy.md) § 6 names is always asked. Write the failing test, list the decision, go on with the others.

- **A placeholder or sample data on a shipped screen** (FS §4): build it, hide it behind a flag that is off, or remove it?
- **A new route, or a route removed** (FS §1, §2): an outside consumer may call it.
- **Anything a plan gives or costs** (EN): the test shows both values, the owner says which is right. Old customers' plans never change silently.
- **An edit to the tracking plan, or a renamed event** (AN §1 to §4): dashboards break.
- **Moving a conversion event** (AN §5) that an ad platform or revenue report reads: old and new numbers no longer mean the same.
- Sign-in, payment, tenant boundaries, destructive data changes, a new dependency.

## 3. Each finding, one at a time

1. **Refute it first** ([`refute-before-report.md`](../../../snippets/refute-before-report.md), [`precedents/product.md`](../../../snippets/precedents/product.md)). Refuted: leave it, say why. Unconfirmed: settle it first.
2. **See it fail**, on the check and not on its setup. Extend the project's own test where one exists. Keep the failing line; for a script, its exit 2. Otherwise no fix.
3. **Fix the shared cause**, copying the sibling that does it right.
4. **See it pass, in every form of the fault**, with the look-alike unchanged: the webhook still has no caller, the intent event still fires on the click, the old plan keeps its limit. The detector is quiet on the changed files, and nothing is new.
5. **Siblings.** Say it as a cause ("the wrapper drops the prefix", not "one page fails") and search for it: `N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../../../snippets/fix-bug-core.md)).

The checks V409 to V429 are written out in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Product.

| Finding class (detector) | Check | Fix, and never |
|---|---|---|
| FS §1 call with no route (`feature-surface-scan`) | V409 | correct the call or serve the route; the prefix once, in the wrapper; a failed access check refuses. Never a stub or a swallowed error |
| FS §2 route nobody calls | V409, the other way | connect it, write who uses it (`<method> <path> — <reason>`), or remove it (§ 2) |
| FS §3 link to no page | V410 | the real route, through the project's route constants. Never a catch-all redirect |
| FS §4 placeholder | V411 | the user's choice; sample modules out of the shipped imports |
| FS §5 control that does nothing | V412 | connect it or remove it. Never `disabled` forever |
| AN §1, §2, §4 code and plan differ (`tracking-plan-scan`) | V413: `event-inventory.py --plan`, exit 2 → 0 | fire it at its outcome with its properties, or change the plan with its owner's yes |
| AN §3 two spellings | V414 | one spelling through the typed wrapper; the old name mapped. Never the plan changed to match a typo |
| AN §5 counted too early | V415: failed write → 0 events, confirmed → 1 | into the confirmed branch, or named for the intent it measures |
| AN §6 counted twice | V416 | a stable callback, fired by the handler, one `event_id` on client and server |
| AN §7 any text accepted | V417 | names and properties typed from the plan |
| EN §1 two values (`entitlement-consistency-scan`) | V418 | one source that page, billing and gate read |
| EN §2, §4, §5 gate and catalog | V419 | the key typed from the catalog, the same key on screen and server, unknown refuses. Never a typo added to the catalog |
| EN §3 plan name in a check | V420 | ask the catalog for the feature |
| EN §6 billing | V421 | a lookup key or a value per environment; read every page; take access away |
| TR §1, §2 criterion and test (`acceptance-criteria-check`) | V427 | a test carrying the id that asserts the outcome |
| TR §3 Gherkin | V428 | the missing step written, the unused one deleted unless its feature is tagged out |
| TR §4 cannot be proved false | V429 | not closed here: the author rewrites it |
| LR, SC (`launch-readiness`) | V422 to V426: `readiness-score.py --rule=<id>`, exit 2 → 0 | the owner's words into `## Readiness fields`, or an owners-file line. Never sample text or a guess |

## 4. After the last finding

```bash
for t in test-integrity oracle-check; do
  p=.claude/scripts/$t.py; [ -f "$p" ] || p="$HOME/.claude/templates/repo-baseline/.claude/scripts/$t.py"
  python3 "$p" --base="$FIX_BASE" --json
done
```

Exit 1: still open. Exit 2 or no script: `self-check: blocked`, read the diff by hand. A swallowed error, a skipped test or an existing expected value changed to pass is never a fix.

- Tests, typecheck and lint, with the project's route, link and tracking tests in full. A tool that did not run is `blocked`, never green. `@verifier` (`refute`) reads each blocker's fix without your reasoning.
- One finding, one commit, where the repository allows it: `fix(product): <what the user met> (<finding id>)`. Otherwise leave it staged and say so.
- Mark each finding in the report or a `-fix.md` beside it, with the closure table. One line in `ai/dynamic/changelog.md`; each decision owed in `ai/status.md`.
- Run `/audit-requirements --repo` again on what was touched. The verdict must not get worse.
- A class seen in two audits: propose an ADR and a check in CI.

## 5. Output

```
## /product-fix: <N closed · M staged · E waiting for you · K later>
Input: <report> (<total> findings; sent on: <command n, …>)
| Finding | Class | Check | Test (file): before → after | Look-alike unchanged | Commit or state | Detector |
Waiting for you: <finding: the decision, both values, whom it affects>
Owed by an owner (LR, SC): <finding: field, person>
Tools: <each: PASS | blocked (why)>
Audit again: <was → now>
Status: COMPLETE | INCOMPLETE
```

A row with no failing-first proof, or a detector that still reports, is not closed. COMPLETE only when every MUST FIX is closed or waiting for the user, and the second audit is no worse.

End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): MUST FIX, SHOULD FIX, OPTIONAL, each with both ends, the fix and its check; for a waiting item the decision, for an owed field its owner. Nothing left: one line.
