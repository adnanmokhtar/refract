---
description: "Bring V2 up to date with what V1 merged since last time: pull V1, list its new commits, say what each changes, port those that change behaviour, prove every hunk is accounted for, move the watermark. After /migrate, while V1 still ships."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
disable-model-invocation: true
---

# /migration-sync [<scope>]

The unit of work is a V1 commit. V1 says what the system must do; V2 says how it is built. A V1 change is written again in V2's structure, never copied.

**Only while the port runs.** Under `v1_status: reference` revert nothing toward V1 unless the owner names the piece. V1 `frozen` has no new commits: use `/migrate --re-audit`. V2 never at parity: `/migrate` first.

Needs: `v1_root` a git checkout; a ledger with rows; a clean, green V2. Anchors in `_v2-anchors.md`: `v1_remote` (default `origin`), `v1_branch` (default the upstream of V1's branch), `v1_sync_state` (default `ai/migration/sync-state.md`); defaults used are printed. Read first: `.claude/rules/migration-discipline.md`, `ai/patterns/feature-port.md`.

## Flags

| Flag | Effect |
|---|---|
| `--since=<sha>` · `--until=<sha>` | first and last commit instead of the watermark and HEAD |
| `--analyze-only` | stop after step 3 · no code, no watermark |
| `--plan` | stop after step 4 with a plan file ([`plan-flag.md`](../../../snippets/plan-flag.md)) |
| `--dry-run` | list commits with their class, write nothing |
| `--bootstrap` | write V1's HEAD as the watermark and port nothing; only right after a green `/migrate` |
| `--no-pull` · `--offline` | take local V1 as it is · go on when the fetch fails; both are written in the record |
| `--v1-branch=` · `--v1-remote=` · `--allow-dirty` (V2 only) · `--max-parallel=` · `--include-dead` · `--no-boot-check` | as named |
| `--re-audit-touched` | step 8 audits each touched row whole |

## 1. Pull V1

```bash
git -C <v1-root> status --porcelain          # must be empty
git -C <v1-root> fetch <v1-remote> --prune --tags
git -C <v1-root> rev-parse --abbrev-ref HEAD # must equal <v1-branch>, not detached
git -C <v1-root> merge --ff-only <v1-remote>/<v1-branch>
git -C <v1-root> rev-parse HEAD              # v1_head
```

**Refuse, do not guess:** V1 is dirty; it is on another branch or detached; the fetch fails; it has commits its remote lacks; it is not a git checkout; its branch has no upstream and no anchor names one.

## 2. List the commits

The watermark file:

```yaml
---
last_synced_v1_commit: <sha>      # every V1 change up to here is settled in V2
last_synced_at: <UTC>
last_sync_run: sync-<date>-<time>
v1_remote: origin
v1_branch: main
offline_runs: 0
deferred:                         # left out on purpose; does not hold the watermark
  - { commit: <sha>, reason: "<why>", decided_at: <date>, evidence: <path> }
---
```

```bash
git -C <v1-root> log --first-parent -m --reverse --name-status --format='commit %H %s' \
    <last_synced_v1_commit>..<v1_head> -- <paths-if-scoped>
```

Keep `--first-parent -m`: `--no-merges` loses every pull request merged with a merge commit. A merge's own commits: `git log <merge>^1..<merge>^2`.

- **No watermark yet:** take `--since`; else print the oldest `v1_commit_pinned` among finished rows as a suggestion and halt.
- **A touched path whose feature has no row, or was never ported:** class `needs: full-port`; it goes to `/find-and-fix <id>` and does not hold up the others.
- **More than 60 commits or 400 files:** halt and propose `--until=<tag>`. No commits: say V2 is current and stop.

## 3. What does each change mean?

Read V1 only, write `ai/migration/sync/<run-id>/analysis.md`, one part per commit, each claim with `path:line`: what changed, which feature, API or screen or both, which rule, check, permission, table, DTO or route, who else calls the changed symbols. Class:

- `behaviour`: ports.
- `refactor-only`, `mechanical`: does not port; one line why.
- `dead-v1`: six axes at zero; goes to `deferred` with the evidence.
- `needs: full-port`.

## 4. Map before writing

For each `behaviour` commit add to `ai/migration/mapping/<feature>.md` the table `| V1 change (path:line) | Business requirement | V2 site (path:line) | Shared V2 part reused | Behaviour delta |`. The requirement is said in words, not V1 code. An empty "reused" cell where V2 has such a part is an error.

## 5. Port

Trivial and standard: `/find-and-fix <id>`; heavy: `/port-feature <id> --heavy --unattended`; `needs: full-port`: the whole feature. Commits on one feature go in V1's order. One V2 commit per feature: `port(<feature>): absorb V1 <first>..<last>: <requirement>`.

## 6. Count

Every behaviour hunk ends **ported** (V2 `path:line`), **not ported on purpose** (accepted ADR with `user_decision_quote`, or dead-code evidence) or **deferred** (a blocker's id). There is no fourth answer. `changes_in` differs from `changes_closed`: halt and name the hunks. For each changed rule, check, permission, field, button, route and shape check the API side and its screen.

## 7. Prove

Report each on its own line: types; lint (no new finding); the suites of the touched features (the full suite only when asked, [`test-level.md`](../../../snippets/test-level.md)); a parity test pinned to the absorbed commit per behaviour change; the screen's reads against a real API sample when both sides moved; each touched permission and check, allowed and refused; e2e when it can run; the `smoke-verify` skill. No test for something: say so and say what you did instead.

## 8. Audit again

One [`parity-auditor`](../agents/parity-auditor.md) per touched feature reads **the raw V1 diff**, not `analysis.md`: anything missing, half ported, copied in V1's shape, or an earlier port this change proves wrong. A `done` row is reopened. Findings go back to step 5; an open one is a blocker.

## 9. Move the watermark

To the newest commit such that **every commit up to it** is settled. Commits 1, 2, 4 and 5 done and 3 blocked: the watermark is 2; 4 and 5 are recorded as `ported-ahead-of-watermark` and not ported twice. Nothing forces it past an open commit. Write `ai/migration/sync/<run-id>/record.md` (commits, classes, outcomes, V2 commits, tests) and the watermark file.

## Output

```
Sync complete
V1:          <root> @ <branch>      Absorbed: <a>..<b> (<n> commits: <classes>)
Watermark:   <old> → <new>          <why it stopped, if it did>
Features:    <name>: API | Web: <what changed>
Changes:     <n> hunks: <n> ported, <n> not on purpose, <n> deferred
Tests:       <each lane>            boot-check: <…>
Deferred:    <sha>: <why> → <command>

Not validated: <… | none, full suite ran>
Risks:         <… | none identified>
Revert:        git revert <first>..<last>
Next:          <command>
```
