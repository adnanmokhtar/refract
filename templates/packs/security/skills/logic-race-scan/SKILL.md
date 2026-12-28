---
name: logic-race-scan
description: "Checks money, stock, coupons, limits and permissions for abuse: prices trusted from the client, skipped steps, double spend, races, retries charged twice, roles granted too high. Not for whose record an id opens (@api-security-reviewer)."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: logic-race-scan

Every line is correct, and the gap between two of them loses money, stock, a limit or a permission.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/logic-race-scan.sh <root>`; its groups are numbered apart from the classes: 2 and 3 → §1, §3, §13 · 4 → §2 · 5 → §3 · 6 → §4 · 7 → §5 · 8 → §5, §6 · 10 → §7 · 11 → §8 · 12 → §9 · 13 → §15 · 14 → §11, §10 · 15 → §12 · 16 → §13, §14. Group 1 ranks the files, 9 is what already protects 7, 8 and 10. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`. Too long to answer line by line: take 1, then 7, 8 and 10 minus 9, and report the rest as `live, unreviewed (n)`.

Read the ORM and its version from the lockfile, then its file: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md). The wrong ORM makes every safe site look like a race.

For each candidate **state the invariant in one business sentence**; none to state → not this skill's. Then find where it is enforced:
- nowhere, or only in the client → finding;
- on the server in a separate statement from the write → race, unless a lock, version, conditional update or unique index ties them;
- in the same statement → dismiss, naming that line.

## Classes (the number is the §)

1. **Client-trusted values.** Validation is not recomputation. The same field is input for a catalog admin and server-owned for a buyer: read who calls.
2. **Out-of-range numbers:** `NaN` passes every compare. **A cap checked per line falls to a repeated line:** sum per key first, or refuse duplicates; the same when a ledger key is built from one line (4e).
3. **Workflow step skipping:** a state write with no "from which states" in its `WHERE`, lock or state machine; a late provider event reopening a settled record.
4. **Missing idempotency:** a key or provider event id under a unique index, written in the same transaction. `if (paid) return` is §5.
5. **Check-then-act.** A transaction at the default level does not close it. Order of fixes: conditional update and rows affected; row lock across both; version with retry; parent lock for a count. **The clamped debit** (8c): check, paid side effect, then `max(0, …)`: every parallel request gets the effect.
6. **Single-use enforced by read-then-write:** `UPDATE … WHERE used_at IS NULL` and count rows, or a unique row per user.
7. **Find-or-create without a unique index.** A model's uniqueness rule is a read. Wrong columns, or `A@x` against `a@x`, still fail.
8. **Limits held in one process** (11b counts them).
9. **No rate limit on abuse-prone actions:** a limiter is keyed by the thing guessed, uses a shared store, and caps the code's whole life.
10. **Entitlement checked at the wrong time:** at start and not at commit, or from a token.
11. **Inactive accounts still acting:** login, refresh **and** each request read the account's state; also routes that need no permission, keys minted by a removed member, their invites.
12. **Limits enforced only in the UI.**
13. **Privilege grants beyond the grantor**, a member's key that acts as the owner, a colleague's password reset, a paused member resumed, the last owner demoted.
14. **Account-takeover flows:** a credential or address changed with no fresh proof, the old address not told.
15. **Per-role authorization matrix.** Group routes by identical guard chain. Columns: anonymous, user, other tenant, admin, deactivated, expired plan, a key minted by a member, plus the project's roles. Proof per cell: a test through the **real** guard, a traced unconditional guard, or a probe. Else `UNPROVED`. A changing route with no stated policy is a finding.

**Critical:** money or credit moved without payment, or self-made admin. **Medium:** a limit only in the UI, a per-process limiter, float drift. The rest is high.

## Proving a race

Only on a local or staging host the operator named, test accounts, provider in test mode; never production. Send 20 at once (`seq 20 | xargs -P 20 …curl`): one success and one change pass, more confirm it. A pass does not clear code with no primitive, and a race read from code stands without a probe. The fix's test runs two calls at once on a real database.

Deadlocks and lost updates with no value in them → `transaction-scan`.

## Output

```
logic-race-scan — <scope>
1. src/wallet/withdraw.service.ts:41   [report-with-fix]  critical
   §5 — a balance never goes below zero: check (:38) and debit (:41) are separate, no lock.
   Fix: UPDATE … SET balance = balance - :amt WHERE user_id = :u AND balance >= :amt; 0 rows → 409.
Matrix: 14 routes in 5 guard classes × 6 roles: 61 proved · 17 UNPROVED · 2 FAIL
Class coverage: §1 checked (9 hits → 1) · §10 N/A (no plans) · … all fifteen
```

Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
