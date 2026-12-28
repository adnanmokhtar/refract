---
name: adr-template
description: "The form of an architecture decision record: what must be in it, numbers and status, how one replaces another. For writing or judging an ADR; the steps are /add-adr."
kind: ai-pattern
pack: documentation
---

# Pattern: ADR Template

An ADR says why a choice was made, so nobody has to argue it again. One choice, one numbered file, in the project's own ADR folder (`/add-adr` finds it). Write one when the choice limits what can be built later, reasonable engineers would disagree, or an earlier ADR is reversed; not for naming, a version bump, a bug fix, or a choice not made yet.

**It does not ship without:**
- A cited reason in Context: an incident, a number, a deadline. "We need scalability" is not one.
- Two or more real alternatives, each refused for a reason tied to that Context.
- At least one thing that gets worse.
- The file or commit that implements it, when its status is `Accepted`.
- The path of the ADR it replaces, if any. "Nothing conflicts" is said only after reading the folder.

## The form (the project's own ADRs win over it)

```markdown
# ADR NNNN: <the choice itself, as an order: "Use Postgres as the primary store">

Date: YYYY-MM-DD
Status: Proposed | Accepted | Deprecated | Superseded by ADR-NNNN

## Context
50 tenants today, 5,000 expected in 18 months. One SQLite file per tenant cannot serve cross-tenant
reports and needs one backup per tenant.   <the number or incident that forced it>

## Decision
We use PostgreSQL 16, one cluster, shared schema.   <present tense, never "we should consider">

## Consequences
- Easier: one backup with point-in-time recovery.
- Harder: tenant isolation is now our code's job (ADR 0008).
- We now have to maintain: replication, version upgrades.
- We knowingly give up: one tenant's bad query can slow others.

## Alternatives considered
- **One schema per tenant**: refused because every migration would run 5,000 times.
- **<B>**: refused because <reason tied to Context>.

## Open questions (optional)
- <what would make us look at this again>
```

## Numbers and status

- `NNNN-kebab-title.md`, in the width the folder uses. A number is never used twice. The title carries the choice: `0007-use-postgres-as-primary-store.md`, not `0007-database.md`.
- `Proposed` → `Accepted` (in force) → `Deprecated` (still true, not how we would choose now) or `Superseded`.
- **Replacing one:** the new ADR says `Supersedes ADR-NNNN`; in the old one only the status line changes, to `Superseded by ADR-MMMM` with a link. Its body is never rewritten.
- The code moved on and the ADR still says `Accepted`: change its status.
