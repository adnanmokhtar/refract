---
description: "Track what another repo must ship before a migration row can go on: register the need with its exact contract, draft the request, follow it, and retry the blocked rows when it lands."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /cross-repo-task <register | list | update | close | reopen | drain>

The registry is `ai/migration/cross-repo-tasks.md`. It writes files here and drafts the request; it never pushes, opens a PR or writes to the other repo. An open product decision is an ADR, not a task.

| Call | Does |
|---|---|
| `register <feature-id> "<what is needed>" --upstream=<repo> --owner=<name> [--severity=low\|medium\|high\|critical] [--upstream-pr=<url>] [--contract=<spec>]` | new task `XR-NNN` |
| `list [--status=<s>] [--stale]` | show tasks; `--stale` is open over 30 days |
| `update <id> --status=<open\|in-flight\|landed\|abandoned> [--upstream-pr=<url>] [--evidence=<url>]` | change it; `landed` and `abandoned` need `--evidence` |
| `close <id> --evidence=<url>` | same as `update --status=landed` |
| `reopen <id> --reason="<text>"` | landed or abandoned goes back to open and blocks its rows again; for when what merged is not the contract |
| `drain` | retry the rows whose task landed |

## register

1. The feature is in the ledger; otherwise `/migration-scan`.
2. **Fix the contract:** method, path, request, response, errors, or the shared type. Without `--contract` work it out from the text and have the user confirm it. Too vague: halt and ask; no task without a contract, because `drain` checks against it.
3. Write the task:

   ```yaml
   - id: XR-003
     feature_blocked: F042            # or a list
     upstream_repo: <repo>
     owner: <name>
     severity: high
     description: "<what is needed>"
     expected_contract: "POST /v2/orders/{id}/refund {amount:int, currency:str} -> 201 {refund_id:str, status:str}; 409 on already-refunded"
     request_artifact: ai/migration/cross-repo-requests/XR-003.md
     status: open
     registered_at: <UTC>
     upstream_pr: ""
     history:
       - <UTC>: registered
   ```
4. The row: `cross_repo_task: XR-003`, `status: halted`, `halt_reason: cross-repo (XR-003)`.
5. The request, ready to send: which feature waits and what it cannot do, the contract as the acceptance test, the task id. Tell the user who to send it to.

## drain

For each landed task: **check the contract** in the merged code or the live API; `landed` says only that the other repo merged. Not there: do not retry; propose `reopen`. There: `/find-and-fix <id>` for each blocked row, in parallel, one writer per file. Clean: the row is `done`. A new gap: it stays halted with the new reason.

Every event is one line in `ai/migration/_history.md`. An open or in-flight task makes `/migration-final` INCOMPLETE.

Output: task id, blocked features, owner, status, request path, next command; for `drain`, each feature with its result. Two tasks that wait for each other, one open over 30 days, or five waiting on one repo: say so.
