---
name: threat-model-method
description: "Use when asked what could go wrong with a planned feature, or to threat-model it: lists threats boundary by boundary (STRIDE, LINDDUN) with the control for each. The method behind /threat-model."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# threat-model-method

Finds the threats of one feature, boundary by boundary, before it ships. A threat names the component, who attacks, what they gain, and the control. "Could be vulnerable to SQL injection" is not a threat.

## Halt conditions

- A row with no component path and trust boundary.
- An impact or likelihood with no one-line reason tied to the attacker.
- A mitigation written as a promise, with no `path:line` or ticket.

These three are the only copy: `/threat-model` Phase 6 enforces them from here.

## STRIDE

| Letter | Threat | Look for |
|---|---|---|
| **S** | pretending to be someone | forged or stolen token, session, webhook sender |
| **T** | changing data | injection, a tampered body, CSRF |
| **R** | denying an action | no audit record |
| **I** | leaking data | errors, another tenant's rows, open storage |
| **D** | stopping the service | no limit on size, rate or cost |
| **E** | gaining power | a missing permission or ownership check |

Personal data involved: add **LINDDUN** (linking, identifying, non-repudiation, detecting, disclosure, unawareness, non-compliance). Once the code exists, `@data-privacy-reviewer` audits it.

## Flow

1. Draw the system: actors, services, stores, outside services.
2. Mark each place where outside input enters, or data crosses a trust level.
3. For each one, go through **every letter**. Nothing there: write `none — <why>`. A skipped letter looks like one nobody checked.
4. Rank by impact × likelihood for that attacker. The same hole differs for an anonymous visitor and a signed-in tenant.
5. Mark the control `EXISTS <path:line>`, `PARTIAL` or `MISSING <ticket>`. "Our WAF handles it" needs the rule.
6. Save as `ai/audits/threat-model-<feature>-<date>.md`. Fix the top rows before release.

## Output

```
## Threat Model — Order Placement
Boundary 1: client → POST /orders   entry: <controller:line>  authz: <guard:line>  store: <repo:line>

T-01  T  Caller sends `price` and the server trusts it.
         Persona: anonymous, trivial to try. Impact HIGH × Likelihood HIGH.
         Mitigation: MISSING — recompute from product_id. Ticket ORD-42.
T-02  I  Tenant A reads tenant B's order by id.
         Persona: signed-in tenant user. Impact CRITICAL × Likelihood MED (one forgotten filter).
         Mitigation: EXISTS — scope at <base repository:line>; leak test at <test:line>.
Open issues, in order: 1. T-01
```

Run it for a new public endpoint, a login or permission change, a new store of sensitive data, a new outside service, and before a major release. `/threat-model` is the full session; `/security-audit` later proves each EXISTS.
