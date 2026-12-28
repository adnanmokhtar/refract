# Business domain (Tier 2)

What the product is about and its words. Filled at `/setup-project`, from `~/.claude/templates/business-domains/<detected>/glossary.md` when a domain is detected.

Last updated: <YYYY-MM-DD>

> **Provenance is mandatory in this file.** Nothing here can be read off the code, nothing checks it later, and decisions inherit it. Each claim carries one marker: `[found: <source>]` a real, nameable source (a doc here, a URL with a date, a transcript, a ticket) · `[inferred: <basis>]` derived from something in the repo, and from what · `[unconfirmed]` nobody here knows: the honest default, and a question for the team. **A model's recollection is not a source.** No marker → write `[unconfirmed]`. `/setup-project-health` lists them.

## Domain

- **Detected domain**: <ecommerce | healthcare | fintech | ... | unknown>
- **One-line summary**: <what this product does for whom>

## Primary entities

| Entity | Definition | Notes |
|--------|------------|-------|
| <EntityA> | <definition> | |
| <EntityB> | <definition> | |

## Vocabulary

- **<term>**: <definition>
- **<term>**: <definition>

## Regulatory / compliance hooks

- <None | GDPR | HIPAA | PCI | SOC2 | ...> — <one line how it affects the codebase>

## Detection signals (for agents)

- <signal keywords or patterns that map to this domain>
