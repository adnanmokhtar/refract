# ai/core/

The IMMUTABLE foundation — domain language, architecture invariants, base abstractions. Files here are the ground truth other docs reference.

## What goes here

- `glossary.md` — domain entities + vocabulary (populated from `business-domains/<domain>/glossary.md` if a business domain was detected); the entity inventory / ERD lives inline here.
- `stakeholders.md` — roles + their workflows (from `business-domains/<domain>/stakeholders.md`).
- `invariants.md` — system-wide rules that MUST hold (e.g., "every order has a tenant_id", "no PHI in logs").

## How to use

- New team member's first read.
- Reference from `CLAUDE.md`, `AGENTS.md`, agent prompts, ADRs.
- Update when domain language shifts (rare; major release events).

## Difference from `ai/patterns/`

- `core/` = **what** the system is (entities, vocabulary, invariants).
- `patterns/` = **how** to do things (data access pattern, error handling pattern, etc.).

## Empty?

If this folder is empty, `/setup-project` didn't detect a business domain. To populate:
- Run `/setup-project --refresh` and name the domain in words ("this is an e-commerce shop"), OR
- Manually copy from `~/.claude/templates/business-domains/<your-domain>/glossary.md` and `stakeholders.md` here.
