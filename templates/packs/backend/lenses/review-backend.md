# Backend review lens

> **Who reads this.** `@code-reviewer`, when its brief names `lens: .claude/lenses/review-backend.md`: backend diffs from `/review-changes`, `/fix-bug`, `/add-feature`, `/add-endpoint`, `/backend-fix`. It replaces that agent's own questions and output. `@api-reviewer` asks the same questions with the detectors' proof.

## Read first

The start-up file and what it calls: which validation step, error handler, response mapper, adapter and serializer settings really ship, and their versions from the lockfile. Then the contract (API spec, `ai/api-conventions.md`, `ai/patterns/api-contract.md`). Then every changed file whole and its callers.

## Ask

First write down everything wrong you see in the changed files, of any kind. Then open `.claude/commands/backend-audit.md` § The questions and, for what you did not see, put each group to the changed files of that kind. Note each class `found` or `looked, none`. Most of these faults are something missing, so ask every create, list, optional field, error path, job and schedule. Then ask:

- May this caller touch this record, not only this route? Is the tenant taken from the session?
- Related writes in one transaction, no outside call inside it, nothing queued before the commit?
- A query per row, or a list with no maximum?
- An outside call with no timeout, or retried when it is not safe to repeat?
- The same request, message or webhook twice: one effect?
- A log line with the request id, and a metric, where siblings have them?

## Refute

Drop it when a base class, guard, wrapper or the framework at this version handles it, when the contract documents it, or when [`precedents/backend.md`](../../../snippets/precedents/backend.md) settles it and its "must be true" is met. Not in the diff: Pre-existing. No request or run you can name: Unconfirmed. One wrapper is one finding with every place listed. A BLOCKER or HIGH goes to `@verifier` first ([`refute-before-report.md`](../../../snippets/refute-before-report.md)), else mark it `self-verified`.

Drop nothing for being small or in no class; in doubt it is Unconfirmed. Print every one with its line.

Refuse a fix that hides the fault: validation loosened, a field made optional to silence a 400, every error mapped to 400, a status changed to match a wrong test, a check switched off.

## Output

```
/code-reviewer (lens review-backend) — <scope>
Wiring: <start-up file:line · validation · error handler · versions | UNREAD>
Verdict: PASS | CONCERNS | FAIL          (APPROVE | REQUEST_CHANGES | BLOCK)
BLOCKERS / REQUESTS / NITS (N): <file:line> — when <input>, <what happens> instead of <expected, by which source> — Fix — Verify
Pre-existing (N) · Unconfirmed (N): <the request that settles it> · Routed (N): <class → owner pack>
Classes: VB · EE · HC · WF · JL · ST, each found | none
```

### Production-readiness verdict

For a new or changed endpoint, one row each with its evidence (a line plus a test or live call that read the result back): `edge-validation` · `error-envelope` · `txn-boundary` · `idempotency` · `no-N+1 / bounded` · `authz-not-authn` (a 403 test for the wrong role; a 401 is not enough) · `log+metric+trace`. Values: `MET`, `UNMET`, `SKIPPED` (evidence could not be run here; write the request), `n-a <why>`. No evidence is never `MET`; a `SKIPPED` row means not certified.
