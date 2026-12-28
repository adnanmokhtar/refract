---
name: workspace
description: Workspace rules
kind: rule
---

# Workspace rules

For work done from the folder above the sibling repos.

- **Read a sibling's root `CLAUDE.md` before editing in it.** Its rules do not load from here, and siblings differ (v1 and v2 of one app do).
- Edit only repos registered in `PROJECTS.md`. Anything else beside them needs the user's yes.
- **The contract comes first.** Path, method, request, response and error shape, or the shared type, written and approved before any consumer code.
  Every repo builds against that text, never a paraphrase.
- **Class every contract change `additive` or `breaking`**, after searching the whole workspace for its consumers. Breaking for a repo out of scope is a
  halt: version it, or widen the scope.
- **The producer ships first and backward-compatible**, or behind a version or a flag. PRs in two repos never merge at the same moment, so a change that
  needs both at once is forbidden.
- **Verify a consumer against the shape that shipped**: generated types, a real call, a contract test. Hand-written types compile against a field the
  producer stopped sending: that is `unverified`, and the report says so.
- A frontend change that needs an API change nobody shipped: stop and say so. No patch around it.
- A new dependency in any repo is reviewed before install.
- User-facing text goes into every locale that frontend ships, with the same key for the same idea across frontends.
- **Commit each repo separately**, and only when the user approves.

The same three contract rules hold inside one repo that has both sides: `ai/conventions.md` § Cross-stack contract verification.

## Commands

- `/project-map`: the registry, or where a concept lives across siblings.
- `/sync-contract`: one producer change, every consumer it breaks. Reports only.
- `/cross-repo-task`: a feature across repos, contract first, producer first.
- `/migration-workspace-status`: where each repo's migration stands.
- `/migration-doctor`: what is wrong in the migration ledgers.
