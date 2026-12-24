---
name: logic-race-scan
description: "Use when asked to check money, stock, coupons, limits or permissions for abuse: prices trusted from the client, skipped steps, double spend, races, retries charged twice, roles granted too high, who may do what per route."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: logic-race-scan

The fault: every line is correct, and the gap between two of them loses money, stock, a limit or a permission.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/logic-race-scan.sh <root>`; its groups are numbered apart from the classes: 2 and 3 → §1, §3, §13 · 4 → §2 · 5 → §3 · 6 → §4 · 7 → §5 · 8 → §5, §6 · 10 → §7 · 11 → §8 · 12 → §9 · 13 → §15 · 14 → §11, §10 · 15 → §12 · 16 → §13, §14. Group 1 ranks the files, 9 is what already protects 7, 8 and 10. `NOT-RUN` was not searched. Send the output to a file; too long to answer line by line, take 1, then 7, 8 and 10 minus 9, and put the rest in the coverage line as `live, unreviewed (n)`. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Read the ORM and its version from the lockfile, then open its file: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md). It names the conditional update, row lock, upsert and per-role test. The wrong ORM makes every safe site look like a race.
3. For each candidate: walk up to the route, consumer or job (none → dead code). **State the invariant in one business sentence**; none to state → not this skill's. Find where it is enforced:
   - nowhere, or only in the client → finding;
   - on the server in a separate statement from the write → race, unless a lock, version, conditional update or unique index ties them;
   - in the same statement → dismiss, naming that line.

**Severity.** Critical: money or credit moved without payment, or self-made admin. High: a paid or approval step skipped, a single-use code reused, a double charge, a deactivated account acting, a grant above the grantor, a code with no attempt cap. Medium: a plan limit only in the UI, a per-process limiter, float drift. Low: beyond any real value.

## Classes

### 1. Client-trusted values
CWE-602. Price, total, discount, tax, currency, role, plan, owner id or status taken from the request and written, charged or used to decide. Validation is not recomputation. The same field is input for a catalog admin and server-owned for a buyer: read who calls.

### 2. Out-of-range numbers
CWE-1284/190/1339. Try `-1`, `0`, `0.5`, `1e9`, `NaN`, `""`, `"12abc"`. No lower bound, `NaN` passing every compare, money in a float, a 32-bit total. **A cap checked per line falls to a repeated line:** sum per key first, or refuse duplicates; the same when a ledger key is built from one line (4e).

### 3. Workflow step skipping
CWE-841. A state write with no "from which states" in its `WHERE`, lock or state machine: ship unpaid, approve your own request, refund twice, status from the body, a late provider event reopening a settled record.

### 4. Missing idempotency
CWE-837. A charge, credit, order, paid message or webhook consumer that runs twice on a retry. Fix: a key or provider event id under a unique index, written in the same transaction. `if (paid) return` is §5.

### 5. Check-then-act
CWE-362/367. Read a balance, stock or limit, then write in another statement. A transaction at the default level does not close it. Order of fixes: conditional update and rows affected; row lock across both; version with retry; parent lock for a count. **The clamped debit** (8c): check, paid side effect, then `max(0, …)`: every parallel request gets the effect. In a shared helper, read each caller.

### 6. Single-use enforced by read-then-write
CWE-837. Coupon, invite, reset link, code, bonus, trial, `max_uses`. Fix: `UPDATE … WHERE used_at IS NULL` and count rows, or a unique row per user.

### 7. Find-or-create without a unique index
CWE-362. A helper is only as safe as the index under it. A model's uniqueness rule is a read. Wrong columns, or `A@x` against `a@x`, still fail.

### 8. Limits, quotas and counters held in one process
CWE-799. A map, cache, mutex or default limiter store counts per process: multiply by workers and replicas (11b).

### 9. No rate limit on abuse-prone business actions
CWE-307/770. Code check, coupon, invite, message send, gift-card balance, reset. A limiter exists, is keyed by the thing guessed, uses a shared store, and caps the code's whole life.

### 10. Entitlement checked at the wrong time
CWE-367. Plan in a token, the client's clock, checked at start and not at commit, a downgrade that keeps the old limits.

### 11. Inactive accounts still acting
CWE-613. Login, refresh **and** each request must read the account's state. Check routes that need no permission, keys minted by a removed member, invites from one.

### 12. Limits enforced only in the UI
CWE-602. For each gate, find the API call and its server check.

### 13. Privilege grants beyond the grantor
CWE-269. A role, invite or key above what the actor holds. Also: a member's key that acts as the owner, resetting a colleague's password, resuming a paused member, the last owner demoted.

### 14. Account-takeover flows
CWE-620/640. Password, email, phone, second factor or key changed with no fresh proof; an email not confirmed at the new address and announced at the old; a token not bound to user and purpose.

### 15. Per-role authorization matrix
CWE-285/862. Group routes by identical guard chain. Columns: anonymous, user, other tenant, admin, deactivated, expired plan, a key minted by a member, plus the project's roles. Proof per cell: a test through the **real** guard, a traced unconditional guard, or a probe. Else `UNPROVED`. A changing route with no stated policy is a finding.

## Proving a race

Only on a local or staging host the operator named, test accounts, provider in test mode; never production.

```bash
seq 20 | xargs -P 20 -I{} curl -s -o /dev/null -w '%{http_code}\n' -X POST "$BASE/<route>" \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' -d '<body>' | sort | uniq -c
```
One success and one change pass; more confirm it. A pass does not clear code with no primitive. The fix's test runs two calls at once on a real database.

## Not here

Object ownership and mass assignment → `@api-security-reviewer`. Tenants → `@tenant-isolation-reviewer`. Tokens and sessions → `@auth-reviewer`. Deadlocks and lost updates with no value in them → `transaction-scan`.

## Output

```
logic-race-scan — <scope>
1. src/wallet/withdraw.service.ts:41   [report-with-fix]  critical
   §5 — a balance never goes below zero: check (:38) and debit (:41) are separate, no lock.
   Fix: UPDATE … SET balance = balance - :amt WHERE user_id = :u AND balance >= :amt; 0 rows → 409.
Matrix: 14 routes in 5 guard classes × 6 roles: 61 proved · 17 UNPROVED · 2 FAIL
Class coverage: §1 checked (9 hits → 1) · §10 N/A (no plans) · … all fifteen
```

A race read from code stands without a probe. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
