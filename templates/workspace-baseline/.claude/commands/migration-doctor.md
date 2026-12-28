---
description: "Find what is wrong in the migration ledgers of all sibling repos: failed checks, blocked dependencies, stale audits, overdue shadows. Read-only."
kind: command
pack: workspace-baseline
allowed-tools: [Read, Grep, Glob, Bash]
---

# /migration-doctor

For a release branch, a phase exit, or a weekly look. Where each repo stands is `/migration-workspace-status`.

1. Run `~/.claude/scripts/migration-doctor.sh --workspace=<dir>`. It takes the repos from `PROJECTS.md`, runs `validate-migration-artifacts.sh --all` in each one that
   has `ai/migration/ledger.md`, resolves dependencies on other repos and flags stale audits. Exit 1: a repo fails. Exit 2: usage, or no repos.
2. Add by hand what it does not check:
   - a row in `V2-shadow` for over 30 days (`shadow_started`): a cutover decision is overdue;
   - two frontends of one product whose rows for the same feature disagree on `parity_test`;
   - a path in `_extracted-codebase.md` § Migration that no longer exists.
3. Print:

```
Migration health — <UTC date>
  Repo | Features | Passed | Failed | Stale | Shadow>30d
Cross-repo dependencies:  ✗ <repo>:<feature> → <repo>:<feature> (<status> — blocker)
Stale audits:             <repo>:<feature> audit_date=<date>, v2_path touched <date>
Verdict: HEALTHY | <n> BLOCKERS, and the one command that clears the first
```

- **Every finding names `<repo>/<ledger row or artifact path>`.** A count lists its rows; "several look stale" is not a finding.
- A blocker in the list is never "HEALTHY". A repo skipped (no ledger, path missing) is named.
- **It never writes.** "Fix X" goes to that repo's `/migration-phase` or `/port-feature`.
