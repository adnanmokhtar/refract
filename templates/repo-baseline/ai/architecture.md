# Architecture

System shape, boundaries and integration points, on one page. The deep layering is in `.claude/codebase-profile.md`; the ADRs that hold it in place are in `ai/decisions/`.

Last updated: <YYYY-MM-DD>

## One-line shape

<Monolith | Modular monolith | N-tier API + workers | Microservices | ...> — <primary frameworks>

## Context diagram (text)

- **Inbound**: <web, mobile, webhooks, CLI, ...>
- **Core**: <services / modules>
- **Data**: <DBs, caches, queues>
- **Outbound**: <3rd-party APIs, email, ...>

## Module boundaries

| Module / bounded context | Responsibility | Key interfaces |
|--------------------------|----------------|----------------|
| <name> | <one line> | <APIs / events> |

## Non-functional targets

- **Scale / SLO**: <targets or TBD>
- **Security**: <auth model, sensitive data handling>
