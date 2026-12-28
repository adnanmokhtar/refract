---
description: "Works out what could go wrong with a feature before it is built: login, payments, personal data, tenants, outside input. Saves the threats, the control for each and the risk that stays. Not for code that exists (/security-audit)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /threat-model <feature>

Find what can go wrong before the code ships, and leave a document the next audit can check.

> **MVP mode:** a five-minute skim: one threat (or `none`) per STRIDE letter, no diagram. Use the full form with three or more trust boundaries, or login, payments or personal data.

- Read `ai/architecture.md`, `ai/decisions/`, `ai/failures/`, the feature's API and schema. Cite controls by requirement id from **OWASP ASVS 5.0.0** (<https://owasp.org/www-project-application-security-verification-standard/>): 5.0 renumbered its chapters, so read, do not remember.
- List every leg first, admin console and jobs included: each place where outside input enters or data crosses a trust level. Each gets **every** STRIDE letter; personal data adds LINDDUN. Nothing there: `none — <why>`, because a skipped letter looks like one nobody checked.
- Per leg, ask what somebody already inside the network would have to forge. "Nothing, they just call it" means there is no boundary, and an API key shared in an env var is not an identity. Name the probe that must be refused: a call from another pod, an old session on a privileged action, a write with the read account, an unsigned image.
- A threat names the component, who attacks, what they gain and the control; "could be vulnerable to SQL injection" is not one. Rank by impact × likelihood **for that attacker**: the same hole differs for an anonymous visitor and a signed-in tenant.
- A second layer under the app is asked for only where the engine offers one: `tenant-isolation.md § The below-app layer`.
- Every threat has a control, or an acceptance with a reason, a date and a person who may accept it. A control is `EXISTS <path:line>`, `PARTIAL` or `MISSING <ticket>`, never "mitigated"; "our WAF handles it" needs the rule. Its **value** was read: a limit of 10 in code and 1000 in the environment is 1000.
- **HALT** on a leg with no rows (people will think it was examined), a row with no component path and boundary, an impact or likelihood with no reason tied to the attacker, or a mitigation that is a promise.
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
