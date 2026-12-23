---
description: "Use when asked to audit IAM or who can do what in a cloud account: wide or admin grants, unused permissions, trust policies, missing MFA, long-lived keys, chains from one role to another. AWS, Google Cloud, Azure. Read-only. Not for permissions inside the application (@auth-reviewer)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /audit-iam

Finds what one stolen identity could reach, and the grant to remove. It changes nothing.

**Each finding names an identifier**: the ARN or resource id, the IaC `file:line`, or the analyzer's finding id. "Some roles look broad" is not a finding. "`role/prod-deployer` has `iam:*` on `*` (`iam/prod.tf:42`); in 90 days it used `iam:PassRole` and `iam:GetRole`" is. A live role that no file declares is itself a finding: `drift: <arn> not declared in repo`.

## 1. Scope

Providers, accounts, people or services or both, production only or all. **A live read uses only the profile the user confirms in this session**, passed on every command; without one, audit the files and mark the rest `NO-DATA(<profile>)`. Read the IAM files, the sign-in setup, and past incidents.

## 2. Look, one identity at a time

Use the provider's own analyzers first; check that any other tool is still maintained.

| Provider | First source |
|---|---|
| AWS | IAM Access Analyzer: **unused access** (roles, keys, passwords, actions), **external access** (one analyzer per region), policy checks, a policy generated from CloudTrail. Then `iam get-account-authorization-details` |
| Google Cloud | Policy Analyzer, IAM Recommender, Security Command Center |
| Azure | `az role`, Entra permissions, Defender for Cloud |

Ask each identity:

- **What may it do?** Admin or `*` actions; a wide action on a wide resource. Compare with what it used.
- **Who may become it?** The trust policy matters more than the permissions: a wide `Principal`, no external id, no condition on the OIDC `sub`.
- **Where does it lead?** Follow each `assume` to the end and write the chain. A chain that reaches the organisation's root is a blocker.
- **How does it sign in?** People: single sign-on and MFA, inactive for 90 days. Services: federation, not keys; a key older than 90 days.
- **What stops it growing?** A role that can create roles needs a permissions boundary. An organisation policy (SCP) is the only limit an account's own admin cannot lift.
- **Is it used?** Say the window. 90 days cannot see a year-end job, so split the list: **removable** (no use, and no periodic job needs it) and **hold** (name the job).

## 3. Before writing

- Every row has an identifier, or it goes. No "some", "several", "appears to", "etc."
- **List every one**; a count with no list cannot be acted on. Long lists go to an appendix.
- Every row has one concrete change: this action, on this resource. Never "review the policies".
- Try to prove each row wrong ([`refute-before-report.md`](../../../snippets/refute-before-report.md)): a boundary, an organisation policy, a condition, a break-glass role with a written owner.

## 4. Report

Write `ai/audits/iam-<date>.md`:

```
## IAM audit: <date>, <provider, accounts>, source <live profile | files only>
Identities: <n> people (<n> with MFA, <n> inactive) · <n> services (<n> federated, <n> with keys) · <n> cross-account roles
CRITICAL  <arn> (<file:line>)  <what it may do or who may become it>. Used: <actions, window>. Fix: <the grant>. Check: <access test>
HIGH / MEDIUM  …
Chains: <a> → <b> → <c>: <what the end can do>. Break at: <link>
Unused: removable <table: principal, action, last used> · hold <table: the job that needs it>
Guards: boundaries <…> · organisation policy <…> · analyzers on <…>
Not looked at: network rules, application roles, database users
```

**Critical:** admin or `*` in production, a chain to the root, anyone may assume. **High:** wide action on wide resource, a person with no MFA, a long-lived key. **Medium:** wide action on one resource, unused grants.

End with `## What to do next`: one numbered list, MUST FIX (open trust, admin grants, chains), SHOULD FIX (narrower scope), OPTIONAL (unused grants), each with the principal or `file:line`, the exact grant, and the test that it can still do its job and no more ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). Then `/audit-iam` again. Nothing found: "Least privilege holds: clear to proceed".

When someone applies it: warn before breaking a trust; check that a "person" without MFA is not a CI job; look for a key inside a function before deleting it.

See also `/provision-tier`, `@security-auditor`, `secret-scan-method`.
