---
description: Build a feature that spans several sibling repos. Contract first, producer first and backward-compatible, each consumer checked against the shape that shipped.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /cross-repo-task "<feature>"

For a change in two or more repos of the workspace. One repo: that repo's own `/add-feature` or `/fix-bug`. A port that waits for another repo to
ship: the migration pack's `/cross-repo-task`, a registry with the same name.

Rules: `.claude/rules/workspace.md`.

1. **Read the real state.** `PROJECTS.md`; then for every affected sibling its root `CLAUDE.md`, `git status`, its branch, and whether that branch is level
   with origin.
2. **Impact matrix**, in dependency order (shared library, API, consumers). For each contract you will change, every consumer the workspace search finds,
   repos out of scope included. The user approves it.

   **Halt before step 3** while any sibling's tree is dirty, its `CLAUDE.md` is unread, its branch is unrecorded, or a changed contract's consumers were not
   searched for.
3. **The contract.** Per boundary: path, method, request, response, error shape, or the shared type; each marked additive or breaking. Breaking for a repo out
   of scope halts: version it, or bring that repo in. The user approves it before any code.
4. **Spec** in `specs/<YYYYMMDD-slug>.md` at the workspace root: the contract, the order, the branch of each repo.
5. **Producer.** Build the contract exactly, additive, or behind a version or a flag. DTOs, endpoints, migrations, tests.
6. **Consumers.** Generate their types from the contract where the stack can; otherwise type the boundary from its text. i18n keys in every locale.
7. **Verify each consumer against the running producer**: regenerated types, a real call, or a contract test. A green build alone proves nothing here.
8. **Commit per repo, on the user's word.** Linked PRs name each other.

**Report**: per repo the diff in short, the contract with its classes, the PRs that belong together, keys added, the result of step 7, what is left, and one line
on what happens if only the producer ships. A UI change: remind the user to check it in that repo's own session.
