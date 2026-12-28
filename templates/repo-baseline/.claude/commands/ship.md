---
description: "Takes the uncommitted work in the tree to a commit, a push and a pull request, asking before each step; stops on secrets, build output and protected branches; `--cleanup` prunes merged branches. For work with no flow of its own. Not a review (`/pre-commit`), nor a project's release."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /ship ["<commit subject>"] [--yes] [--no-pr] [--cleanup]

It packages what is already in the tree. It never writes or edits source, not even a lint error it notices: work that looks unfinished is said, and the user decides.

> **The project's own delivery rules win over this page, and they live in the project, never in this file** (a refresh replaces it). Read them first: the `git` block of `.claude/task-flow.json` (`branchFrom`, `branch`, `prTo`), and `CLAUDE.md` with what it imports: what its "release" means (never this command), the branch shape and base, the PR targets, the branches only a person touches. Where they differ from a step here, follow them and say so in the output.

## The gates

**Ask, and wait for a yes, before each of these: stage, commit, push, open the PR, delete branches.** `--yes` answers them all in advance, for CI or a trusted loop. It never answers a halt, and a halt stops the run before anything is staged, with the question for the user:

- **Never staged:** anything `secret-scan.sh` would flag; `.env`, `.env.*`, `*.pem`, `*.key`, `*.crt`, `*.p12`, `*.pfx`, `id_rsa`, `credentials.json`; `node_modules/`, `dist/`, `build/`, `.next/`, `target/`, `__pycache__/`, `.venv/`; `.claude/HANDOFF.md`. One that is really meant (a new `*.crt` fixture) is named by the user, who runs it again.
- **A lock file changed and its manifest did not:** usually an accident; ask about it by name.
- **On a protected branch** (`main`, `master`, `init.defaultBranch`, `CLAUDE_PROTECTED_BRANCHES`): no commit and no push. Offer a new branch, named the project's way, and carry the changes to it.
- **The remote has diverged:** report it; the user reconciles. Never a force-push, never `--no-verify`.

## The steps

1. **Look:** the status and the whole diff, staged and not, against the halts above. Two unrelated concerns in one tree → offer two commits; under `--yes`, make two.
2. **Stage** the exact paths you showed, never `git add -A`.
3. **Commit** in the project's own message style (Conventional Commits when it has none), with the why in the body when it is not obvious. Show the whole message first.
4. **Push**, with `-u` on a new branch.
5. **PR** (not with `--no-pr`): what and why, how it was tested, and `Fixes #N` when there is one. No `gh`, or not signed in → print the title and body, ready to paste.
6. **`--cleanup`:** after `git fetch --prune`, list the local branches whose upstream is `[gone]`, and ask. For each one:
   - its worktree first: clean → `git worktree remove <path>`; holding uncommitted work → keep it and name it;
   - then `git branch -d`, never `-D`. `-d` refuses what is not merged, and also what was squashed or rebased: list those as `Needs -D (yours to run)`.

## Output

```
/ship — <branch> → <PR title>
Staged:   <N files> · left out: <file: reason>
Commit:   <subject> (<sha>)
Push:     <branch> → origin
PR:       <url> | skipped (--no-pr) | gh unavailable, body printed above
Project rules followed instead of this page: <which> | none
Cleanup:  <branches deleted, worktrees removed> · Needs -D (yours to run): <…> · Kept, uncommitted work: <…> | not run
Halts:    none | <which, and the files>
```
