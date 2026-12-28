# Business flows (Tier 2)

Filled at `/setup-project`, from `~/.claude/templates/business-domains/<detected>/core-flows.md` when a domain is detected.

Last updated: <YYYY-MM-DD>

> **Provenance is mandatory in this file.** Nothing here can be read off the code, nothing checks it later, and decisions inherit it. Each claim carries one marker: `[found: <source>]` a real, nameable source (a doc here, a URL with a date, a transcript, a ticket) · `[inferred: <basis>]` derived from something in the repo, and from what · `[unconfirmed]` nobody here knows: the honest default, and a question for the team. **A model's recollection is not a source.** No marker → write `[unconfirmed]`. `/setup-project-health` lists them.

## Flow catalog

### <Flow name> (P0 | P1 | P2)

- **Actor**: <role>
- **Trigger**: <event>
- **Happy path**: <3–5 bullets>
- **Invariants**: <what must always hold>
- **Failure modes**: <what can go wrong>

## Cross-cutting concerns

- **AuthN / AuthZ**: <how flows enforce identity and permission>
- **Multi-tenant** (if applicable): <tenant boundary in each flow>
