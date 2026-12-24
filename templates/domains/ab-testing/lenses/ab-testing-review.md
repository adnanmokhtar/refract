# A/B testing lens: domain `ab-testing`

Read by `@code-reviewer` on top of its own review. Every finding cites `path:line` and says what it does to the result. An undeclared unit, sample size or consent class is one.

## Checklist

**Assignment**
- Is the arm a pure hash of experiment, salt and unit? Any randomness, clock or per-request roll?
- Is the unit the same on every visit and device, before and after sign-in?
- Does the unit, or the arm, come from anything the caller can set?
- Is the salt its own per experiment? Do weights or salt change while it runs?
- Can a page, CDN or query cache hand one arm to everybody?

**Exposure**
- Is it recorded where the arm is shown, not in `assign`?
- Do all arms record it, control too?
- What stops a second record on refresh, re-render or retry?
- Does it go through the tracking layer, with the server's identity?

**Exclusion**
- Which other experiments touch this surface or metric? Can one unit be in both?

**Result**
- Were sample size, primary metric and guardrails written before launch?
- Does anything read significance before that size, or stop on the first `p < 0.05`?
- Is the split compared with the plan before the decision? Do guardrails block a win?
- Is the analysis unit the assignment unit? Are only actions after exposure counted?
- Can someone run the same query again and get the same number, inside one tenant?

**Safety**
- Can it go back to control without a deploy? Does that reach running clients?
- Is consent checked before enrolling? With none, are all events silent?
- What is in the payload: any email, name, free text or spread user object?

## Severity

- **BLOCKER**: unstable or client-chosen arm; exposure missing, at assignment, on one arm only or counted twice; peeking; no split check before a decision; overlapping tests with no exclusion; personal data in events; people enrolled without consent.
- **HIGH**: no kill switch; arm missing from a cache key; result nobody can reproduce.
