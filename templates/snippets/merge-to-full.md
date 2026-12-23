---
purpose: The parts of /merge-to that one merge needs only sometimes — ordering migrations by the tool that runs them, merging into the release branch, building the tester list, and what to do when GitHub or a branch refuses. commands/merge-to.md names the section to open.
---

# /merge-to: by case

## Migrations

Find them where the stack keeps them: `prisma/migrations/`, `db/migrate/`, `database/migrations/`, `<app>/migrations/`, `alembic/versions/`, `V<n>__*.sql`, `migrations/`.

- **Ordered by name** (a date or number in front, run in sort order: Prisma, Rails, Laravel, Knex, TypeORM, Flyway, golang-migrate). Merge the PRs in the order of
  their migration names. Before each merge, on the combined tree: every incoming name sorts after every name the target holds. One that does not: give it a new prefix, same body, on the PR's own
  branch, push, check again.
- **Ordered by a graph** (each names its parent: Django `dependencies`, Alembic `down_revision`). The combined tree has one head per chain (`alembic heads`, `manage.py makemigrations --check --dry-run`).
  Two heads: the tool's own merge migration, on the merge branch of the PR that made the second one.

Then read two incoming migrations that touch one table together: safe in one order only, or one drops what the other reads? That is a finding.

## The release branch

- What comes in is usually the integration branch, as ONE merge: its open PR into the target, or one opened now.
- A PR may have gone to the release branch alone. An older-named migration on the integration branch would then run after a newer one the release branch already ran, or undo it: rename it on the
  integration branch first. The same question for code: does the integration branch still hold what went in alone?
- After the merge, list the release branch's open PRs whose content arrived this way (their head is an ancestor of the target, or `git cherry` finds every commit). Close them only on the person's word.

## The tester list

One file for the person who tests the branch before the release: what arrives, and how to try it.

- Integration branch: the PRs this run merges. Release branch: every PR it does not hold yet, from the merge commits in `git log origin/<target>..origin/<integration>`.
- For each: its card (the link in the PR body, else the `/task` line in `ai/_history.md` with `branch=<its head>`), and the card's newest `/task` comment that starts with «طريقة التست» / «How to test».
  No card: the PR body's test section.
- Add every open BREAKS and UNCLEAR case of the scenario walk, and every finding not fixed yet.

`ops-local/` is ignored by git; add it to `.gitignore` the first time. `/merge-to main --dry-run` gives the list before the decision.

## When something refuses

- **`gh` is not logged in, or the merge is refused** (branch protection, a hook): print the exact `gh pr merge` lines, stop, and say what merged before it.
- **A PR's branch cannot take the rename** (protected, someone's fork): stop on that PR; name the migration and the name it needs.
- **No way to pick the tests a diff reaches**: say `Combined test: not configured` and run nothing. The full test is the person's word.
- **`coverage-gap` or `/walk-scenarios` absent**: `not installed (testing pack)`. Neither sees a case nobody coded: that is the overlap review's work.
