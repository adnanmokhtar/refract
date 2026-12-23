---
description: "Use before building or shipping a feature that touches login, payments, personal data, tenants or outside input, when asked what could go wrong or for a threat model. STRIDE per boundary: threats, controls, what risk stays, decisions. Not for code that exists (/security-audit)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /threat-model <feature>

Finds what can go wrong before the code ships, and leaves a document the next audit can check.

> **MVP mode:** a five-minute skim: one threat (or `none`) per STRIDE letter, no diagram, no risk paragraphs. Use the full form with three or more trust boundaries, or login, payments or personal data. Start with the skim when unsure.

USE: a new feature of that kind, a new outside service, a release with high stakes, after an incident. NOT: code review, small screen changes.

## Phase 1 — Understand

Write down: what is protected; where outside input enters (page, webhook, queue, upload, OAuth callback); who takes part (visitor, user, admin, partner, system, attacker); what data goes in and out; which controls exist.

## Phase 2 — Organize

The `threat-model-method` skill holds the letters and the halt conditions. Load it; do not restate it.

1. **List the legs first:** every hop where data crosses a trust level, admin console and jobs included. A leg you forget hides its threats.
2. **Run all six letters on each leg.** Nothing there → a row `none — <why>`.
3. **Name the attacker.** The same hole differs for a visitor and a signed-in tenant.
4. **Mark each control** `EXISTS <path:line>`, `PARTIAL` or `MISSING <ticket>`. Never "mitigated".

## Phase 3 — Retrieve

`ai/architecture.md`, `ai/decisions/`, `ai/failures/`, `.claude/rules/security-principles.md`, the feature's API and schema, and **OWASP ASVS 5.0.0** (<https://owasp.org/www-project-application-security-verification-standard/>): cite the requirement id. 5.0 renumbered its chapters, so read, do not remember.

## Phase 4 — Generate

Write `ai/audits/threat-model-<feature>-<date>.md`:

```markdown
# Threat model — <feature> — <date>
## Scope
Feature · trust boundaries · assets
## Data flow
<diagram with the boundaries marked>
## Actors
| Actor | Trust | Can do |
## Threats
### Boundary: public → API
| ID | Class | Threat (persona) | L × I | Mitigation | Residual |
|---|---|---|---|---|---|
| T-01 | E | Role sent in the body (signed-in user) | H × C | EXISTS — role read from the session `<guard:line>` | Low |
| T-02 | D | Login flooded (visitor) | H × H | PARTIAL — limit per address `<config:line>`; per account MISSING, SEC-31 | Medium |
### Boundary: API → database
| ID | Class | Threat (persona) | L × I | Mitigation | Residual |
|---|---|---|---|---|---|
| T-03 | I | Another tenant's rows (signed-in user, one forgotten filter) | H × C | EXISTS — scoped repository `<line>`, two-tenant test `<line>` | Low |
## High-level mitigations
## Decisions
| ADR | Decision |
## Residual risk
T-02 stays Medium because … Accepted by <who>, until <when>.
## Open questions
## Re-audit triggers
Login method, new boundary, new kind of user, new law, new attack on a vendor.
```

A second layer under the app is asked for only where the engine offers one: `tenant-isolation.md § The below-app layer`. A threat under PCI, HIPAA or GDPR names it.

## Phase 5 — Update

ADRs in `ai/decisions/` for each choice. `ai/architecture.md` when a boundary moved. Link the past incident in `ai/failures/`. Attach the document to the feature's PR.

## Phase 6 — Validate

- Run the skill's `## Halt conditions` on every row.
- **HALT on a leg with no rows:** it was not examined, and people will think it was.
- Every threat has a control, or an acceptance with a reason and a person who may accept it.
- Every control names code or config, and its value was read (a limit of 10 in code and 1000 in the environment is 1000). The ADRs exist.
- **No agent sign-off is claimed.** This is a plan. `/security-audit` on the built code verifies it.

## Phase 7 — Improve

A new kind of threat, or a control that worked well → propose a pattern. `/learn-from-task`.

## Output format

```
## /threat-model — <feature>
Document: ai/audits/threat-model-<feature>-<date>.md
Threats: 1 critical / 2 high / 4 medium / 3 low
Mitigations adopted: 8 · Residual high or above: 0 · ADRs: ADR-0042
Enforcement: planned, NOT yet verified. Run /security-audit on the built code.
Re-audit triggers: <list>
```

## What to do next

End with one numbered list ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): **MUST FIX** (likely, high impact, no control) → **SHOULD FIX** → **OPTIONAL**, each with the threat, its place, the fix and the test that proves it. Then `/security-audit` once built. Nothing open: "No unmitigated threats — clear to proceed."
