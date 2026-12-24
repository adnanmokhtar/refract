---
description: "Use when asked to audit, review or check a wallet, credits, balances, a journal, payouts or transfers, or why balances do not match. Finds unbalanced, editable or repeated postings, double spending, float money, cross-tenant transfers and missing reconciliation. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-ledger [<wallet, posting or path>]

Finds where money can be created, lost, spent twice or changed after the fact. Reads code and schema. Runs no posting and touches no real account.

With the business pack installed and a whole product to check, `/audit-business` covers the ledger beside prices, tax and reports; this command goes deeper on one ledger.

## How to run

1. **Scope.** The ledger tables and their migrations, every writer of them (services, jobs, admin, imports, raw SQL), every reader that decides a debit, the comparison jobs. Count the files. Write down first: each ledger table, its writers, its keys, triggers and grants, the cached balance and who writes it.
2. **Read every file whole, freely, first.** Note everything wrong with `path:line`. Walk one top-up, one spend, one refund and one failed retry with real numbers.
3. **Then put each question below to every writer**, for what you did not see. One safe writer clears no other.
4. **Refute.** Drop a note only when you can quote the constraint, trigger, lock or caller that makes it right. In doubt it stays, as `Unconfirmed`.
5. **Print everything that stands**, then ask: what else is wrong that no question named?

## The questions

**!** blocker. *Safe* is what clears it.

**History**
- H1 ! Can a posted amount, account, currency or date be updated or deleted, by code, cascade, admin screen or script? *Safe:* a trigger or missing grant that refuses. Notes and reconciled stamps may change. A rule that ignores the edit in silence is a finding.
- H2 Does a correction mirror the original legs, or recompute them? Can one posting be reversed twice?
- H3 Does deleting a user or tenant remove entries?

**Balance of each posting**
- B1 ! Can legs commit that do not sum to zero for each currency? *Safe:* a deferred trigger, or one posting service that is truly the only writer.
- B2 ! Are legs or the cached balance written in separate transactions, or by helpers that open their own connection?
- B3 ! Is there float, `toFixed` or `parseFloat` in the arithmetic, or an integer past the language's safe range? Do parts of a split add up to the whole?
- B4 Are two currencies in one balance, or an exchange with two legs and no recorded rate?
- B5 Is a sign convention mixed, so that a debit in one file adds and in another subtracts?

**Once**
- I1 ! Can one cause post twice? Read the *schema*: a unique key on the ledger table. An `if (!exists)` is not one.
- I2 Is the key made from the cause, or a new random one on each attempt?
- I3 Does the same key with another amount return the old posting as if all were well? Does the losing caller get a 500?

**Spending**
- S1 ! Is a debit decided on a balance read without a lock, from a cache or a replica? Both are needed: a consistent read and the lock around check and post.
- S2 ! Is the lock released before the post, or taken on a row that may not exist yet?
- S3 Are several accounts locked in no fixed order? Under `SERIALIZABLE`, is the failure retried?
- S4 Which accounts may go negative, how far, and what stops the rest?
- S5 Do holds or pending amounts count against what can be spent?

**Whose money**
- T1 ! Do account ids come from the request with no check that each belongs to the session's tenant, and to a user allowed to spend from it?
- T2 Can a negative or zero amount be sent, turning a debit into a credit?
- T3 Can one person both make and approve a manual adjustment? Is it recorded?

**Agreement**
- R1 Is the cached balance compared with its entries, and the entries with the bank or provider, by amount and at one cut-off? *Safe:* a named outside tool.
- R2 Does that job edit the books, or finish quietly on a difference?
- R3 Do reports sum the ledger with an "as of" date, or a table that changes?

## Report

```
## /audit-ledger: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<…>   <n> files read
Ledger map: <table · writers · unique key · trigger/grant · cached balance and its writer>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <H1 … R3 | other>  <the sequence, with amounts, and what the books say after>. Fix: <in the project's posting service or schema>. Verify: <test on a test database>
Unconfirmed: <path:line>  <class>  <what is open> · <check that settles it>
Classes: H1 <found n | looked, none | N/A why> … R3 · other <n>
## What to do next
```

Every confirmed finding has its own line, low ones too, worst first, each complete by itself. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file not read. A race is proved on a test database only.
