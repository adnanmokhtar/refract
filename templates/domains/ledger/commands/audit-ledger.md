---
description: "Audits a wallet, credits, balances, a journal, payouts or transfers, or why balances do not match: unbalanced, editable or repeated postings, double spending, cross-tenant transfers. Read-only. Prices, tax and reports too: /audit-business."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-ledger [<wallet, posting or path>]

Finds where money can be created, lost, spent twice or changed after the fact. Reads code and schema. Runs no posting and touches no real account. A race is proved on a test database only.

First write the map: each ledger table, its writers (services, jobs, admin, imports, raw SQL), keys, triggers and grants, the cached balance and who writes it, every reader that decides a debit, the comparison jobs. Walk one top-up, one spend, one refund and one failed retry with real numbers. Then put each question to every writer: one safe writer clears no other. A finding falls only to a quoted constraint, trigger, lock or caller; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**History**
- H1 ! Can a posted amount, account, currency or date be updated or deleted, by code, cascade, admin screen or script? Safe: a trigger or missing grant that refuses. A rule that ignores the edit in silence is a finding. Notes and reconciled stamps may change.
- H2 Does a correction mirror the original legs, or recompute them? Can one posting be reversed twice?
- H3 Does deleting a user or tenant remove entries?

**Balance of each posting**
- B1 ! Can legs commit that do not sum to zero for each currency? Safe: a deferred trigger, or one posting service that is truly the only writer.
- B2 ! Legs or cached balance in separate transactions, or by helpers that open their own connection?
- B3 ! Float, `toFixed` or `parseFloat` in the arithmetic, or an integer past the language's safe range? Do parts of a split add up to the whole?
- B4 Two currencies in one balance, or an exchange with two legs and no recorded rate?
- B5 Does a debit in one file add and in another subtract?

**Once**
- I1 ! Can one cause post twice? Read the *schema*: `if (!exists)` is no unique key.
- I2 Is the key made from the cause, or random on each attempt?
- I3 Does the same key with another amount return the old posting as if all were well? Does the losing caller get a 500?

**Spending**
- S1 ! A debit decided on a balance read without a lock, from a cache or a replica?
- S2 ! Is the lock released before the post, or taken on a row that may not exist yet?
- S3 Several accounts locked in no fixed order? Under `SERIALIZABLE`, is the failure retried?
- S4 Which accounts may go negative, how far, and what stops the rest?
- S5 Do holds or pending amounts count against what can be spent?

**Whose money**
- T1 ! Account ids from the request, not checked against the session's tenant and a user allowed to spend?
- T2 Can a negative or zero amount turn a debit into a credit?
- T3 Can one person both make and approve a manual adjustment? Is it recorded?

**Agreement**
- R1 Is the cached balance compared with its entries, and the entries with the bank or provider, by amount and at one cut-off?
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

A line per finding, low ones too, worst first. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file not read.
