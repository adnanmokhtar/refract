---
description: "Works out what could go wrong with a feature before it is built: login, payments, personal data, tenants, outside input. Saves the threats, the control for each and the risk that stays. Not for code that exists (/security-audit)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /threat-model <feature>

Find what can go wrong before the code ships, and leave a document the next audit can check. The `threat-model-method` skill holds the method, the row and its halt conditions: load it first.

> **MVP mode:** a five-minute skim: one threat (or `none`) per STRIDE letter, no diagram. Use the full form with three or more trust boundaries, or login, payments or personal data.

- Read `ai/architecture.md`, `ai/decisions/`, `ai/failures/`, the feature's API and schema. Cite controls by requirement id from **OWASP ASVS 5.0.0** (<https://owasp.org/www-project-application-security-verification-standard/>): 5.0 renumbered its chapters, so read, do not remember.
- List every leg first, admin console and jobs included. **HALT on a leg with no rows:** it was not examined, and people will think it was.
- A second layer under the app is asked for only where the engine offers one: `tenant-isolation.md § The below-app layer`.
- Every threat has a control, or an acceptance with a reason, a date and a person who may accept it. A control's **value** was read: a limit of 10 in code and 1000 in the environment is 1000.
- **No agent sign-off is claimed.** This is a plan; `/security-audit` on the built code verifies it.

Write `ai/audits/threat-model-<feature>-<date>.md`: Scope (boundaries, assets) · Data flow · Actors · Threats, one table per boundary · Decisions · Residual risk · Open questions · Re-audit triggers (login method, new boundary, new kind of user, new law).

```markdown
### Boundary: public → API
| ID | Class | Threat (persona) | L × I | Mitigation | Residual |
|---|---|---|---|---|---|
| T-01 | E | Role sent in the body (signed-in user) | H × C | EXISTS — role read from the session `<guard:line>` | Low |
| T-02 | D | Login flooded (visitor) | H × H | PARTIAL — limit per address `<config:line>`; per account MISSING, SEC-31 | Medium |
```

An ADR in `ai/decisions/` for each choice; `ai/architecture.md` when a boundary moved.

## Output format

```
## /threat-model — <feature>
Document: ai/audits/threat-model-<feature>-<date>.md
Threats: 1 critical / 2 high / 4 medium / 3 low
Mitigations adopted: 8 · Residual high or above: 0 · ADRs: ADR-0042
Enforcement: planned, NOT yet verified. Run /security-audit on the built code.
```

## What to do next

One numbered list ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): **MUST FIX** (likely, high impact, no control) → **SHOULD FIX** → **OPTIONAL**, each with the threat, its place, the fix and the test that proves it. Nothing open: "No unmitigated threats — clear to proceed."
