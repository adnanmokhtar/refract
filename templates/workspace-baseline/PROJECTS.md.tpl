# {{WORKSPACE_NAME}} — Project Registry

Parent workspace containing {{MEMBER_COUNT}} member repos. Claude runs here to execute cross-repo tasks from a single session.

> **This table is the workspace.** Phase 4.0 writes it once and reads it on every later run; a table written by hand is kept, never overwritten.

> **Git shape**: {{GIT_SHAPE}}: *separate repos under one folder, each with its own remote* (commits land per member), or *one git repo with a workspace
> manifest* (commits land once; each member still gets its own setup).

## Registered repos

| Repo | Path | Stack | Port | Role |
|---|---|---|---|---|
| `{{REPO_1}}` | `./{{REPO_1}}/` | {{STACK_1}} | {{PORT_1}} | {{ROLE_1}} |
| `{{REPO_2}}` | `./{{REPO_2}}/` | {{STACK_2}} | {{PORT_2}} | {{ROLE_2}} |

**Role**: `producer` (serves an API or publishes a package), `consumer`, `both` or `standalone`. `/sync-contract` picks the repos to search by it. A member with no
role is searched anyway; a member missing from the table is invisible to every command here.

**Stack** is detected per member, never copied from a sibling.

## Relationships

{{RELATIONSHIPS_DESCRIPTION}}

Write the real seams: which member calls which, at what base path, and where the consumer's types come from (generated, shared package, by hand). Cite the file that
proves the call; a folder named `api` may be a client.

## Commands

`/project-map`, `/sync-contract`, `/cross-repo-task`, `/migration-workspace-status`, `/migration-doctor`: `.claude/rules/workspace.md` § Commands.

## Commits

Per member, after the user reviews its diff. Never across members in one step.

## Hook

`.claude/hooks/dispatch-hook.sh` hands each edit to the member directly under this folder that holds the file: its `pre-edit-guard.sh`, `secret-scan.sh` and `module-boundaries.sh`
before, its `post-edit-check.sh` after. A shell command goes to the `guard-destructive.sh` and `guard-irreversible.sh` of the first member that has them. A deeper member
(`apps/web`), and every other guard, answers only in a session opened in that member.
