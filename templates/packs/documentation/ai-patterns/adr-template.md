---
name: adr-template
description: "Pattern: ADR Template"
kind: ai-pattern
pack: documentation
---

# Pattern: ADR Template

An ADR says why a choice was made, so nobody has to argue it again. One choice, one numbered file, in the project's own ADR folder (`/add-adr` finds it).

**Write one when** the choice limits what can be built later (database, login model, tenant model, sync or queue, a rule many modules follow), reasonable engineers would disagree, or an earlier ADR is being reversed.

**Not for** naming and style (`ai/conventions.md`), a version bump, a rename, a bug fix, or a choice not made yet.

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
<What forced it, with the number or incident. After this the reader agrees a decision is needed.>

## Decision
<What we do, present tense. "We use X for Y, configured with Z", never "we should consider X".>

## Consequences
- Easier: …
- Harder: …
- We now have to maintain: …
- We knowingly give up: …

## Alternatives considered
- **<A>**: refused because <reason tied to Context>.
- **<B>**: refused because …

## Open questions (optional)
- <what would make us look at this again>
```

## Example

```markdown
# ADR 0007: Use Postgres as the primary store

Date: 2026-04-24
Status: Accepted

## Context
50 tenants today, 5,000 expected in 18 months. One SQLite file per tenant cannot serve cross-tenant
reports, needs one backup per tenant, and forces one process per tenant.

## Decision
We use PostgreSQL 16, one cluster, shared schema. Every tenant table has `tenant_id`, enforced in the
base repository, with row-level security underneath. Reports read from a replica.

## Consequences
- Easier: one backup with point-in-time recovery; reports in one query; JSONB for variable product fields.
- Harder: tenant isolation is now our code's job (ADR 0008 sets how it is tested); the SQLite migration.
- We now have to maintain: replication, version upgrades, expand and contract migrations.
- We knowingly give up: one tenant's bad query can slow others. Limits per tenant and slow-query alerts.

## Alternatives considered
- **MongoDB**: refused because orders, stock and accounts change in one transaction.
- **One schema per tenant**: refused because every migration would run 5,000 times.
```

## Numbers and status

- `NNNN-kebab-title.md`, in the width the folder uses. A number is never used twice. The title carries the choice: `0007-use-postgres-as-primary-store.md`, not `0007-database.md`.
- `Proposed` → `Accepted` (in force) → `Deprecated` (still true, not how we would choose now) or `Superseded`.
- **Replacing one:** the new ADR says `Supersedes ADR-NNNN`; in the old one only the status line changes, to `Superseded by ADR-MMMM` with a link. Its body is never rewritten.

## Mistakes

- Several decisions in one ADR: split them.
- A defence of what was shipped, instead of the options weighed.
- The code moved on and the ADR still says `Accepted`: change its status.
- The decision stayed in a review thread or a chat.
