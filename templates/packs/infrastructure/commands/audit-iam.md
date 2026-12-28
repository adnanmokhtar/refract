---
description: "Audits who can do what in a cloud account: admin grants, unused permissions, trust policies, missing MFA, old keys, chains from role to role. AWS, Google Cloud, Azure. Read-only. Not permissions inside the app (@auth-reviewer)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /audit-iam

Find what one stolen identity could reach, and the grant to remove. Change nothing.

**A live read uses only the profile the user confirms in this session**, passed on every command; without one, audit the files and mark the rest `NO-DATA(<profile>)`. A live role that no file declares is itself a finding: `drift: <arn> not declared in repo`.

## Look

The provider's own analyzers first:

| Provider | First source |
|---|---|
| AWS | IAM Access Analyzer: **unused access** (roles, keys, passwords, actions), **external access** (one analyzer per region), policy checks, a policy generated from CloudTrail. Then `iam get-account-authorization-details` |
| Google Cloud | Policy Analyzer, IAM Recommender, Security Command Center |
| Azure | `az role`, Entra permissions, Defender for Cloud |

Of each identity, what gets missed:

- **Who may become it?** The trust policy matters more than the permissions: a wide `Principal`, no external id, no condition on the OIDC `sub`.
- **Where does it lead?** Follow each `assume` to the end and write the chain. One that reaches the organisation's root is a blocker.
- **What stops it growing?** A role that can create roles needs a permissions boundary. An organisation policy (SCP) is the only limit an account's own admin cannot lift.
- **Is it used?** Say the window. 90 days cannot see a year-end job, so split the list: **removable** (no use, and no periodic job needs it) and **hold** (name the job).
- **How does it sign in?** A "person" without MFA may be a CI job. Services: federation, not keys; look for a key inside a function before calling it unused.

## Each row

An identifier (ARN or resource id, IaC `file:line`, or the analyzer's finding id), what it may do against what it used, and one concrete change to one action on one resource, never "review the policies". **List every one**; long lists go to an appendix. Refute it first ([`refute-before-report.md`](../../../snippets/refute-before-report.md)): a boundary, an organisation policy, a condition, a break-glass role with a written owner.

**Critical:** admin or `*` in production, a chain to the root, anyone may assume. **High:** wide action on wide resource, a person with no MFA, a long-lived key. **Medium:** wide action on one resource, unused grants.

## Report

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

End with `## What to do next`: one numbered list, MUST FIX (open trust, admin grants, chains), SHOULD FIX (narrower scope), OPTIONAL (unused grants), each with the principal or `file:line`, the exact grant, and the test that it can still do its job and no more ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). Warn before breaking a trust. Then `/audit-iam` again. Nothing found: "Least privilege holds: clear to proceed".
