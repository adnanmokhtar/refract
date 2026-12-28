---
name: threat-model-method
description: "Lists the threats of one planned feature, boundary by boundary (STRIDE, and LINDDUN for personal data), each with its attacker and its control. The method inside /threat-model, which saves the document; not for scanning code (/security-audit)."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# threat-model-method

Every place where outside input enters, or data crosses a trust level, gets **every** STRIDE letter; personal data adds LINDDUN. Nothing there: write `none — <why>`, because a skipped letter looks like one nobody checked.

A threat names the component, who attacks, what they gain, and the control. "Could be vulnerable to SQL injection" is not a threat. Rank by impact × likelihood **for that attacker**: the same hole differs for an anonymous visitor and a signed-in tenant.

A control is `EXISTS <path:line>`, `PARTIAL` or `MISSING <ticket>`, never "mitigated". "Our WAF handles it" needs the rule.

## Halt conditions

- A row with no component path and trust boundary.
- An impact or likelihood with no one-line reason tied to the attacker.
- A mitigation written as a promise, with no `path:line` or ticket.

## Output

```
## Threat Model — Order Placement
Boundary 1: client → POST /orders   entry: <controller:line>  authz: <guard:line>  store: <repo:line>
T-01  T  Caller sends `price` and the server trusts it.
         Persona: anonymous, trivial to try. Impact HIGH × Likelihood HIGH.
         Mitigation: MISSING — recompute from product_id. Ticket ORD-42.
Open issues, in order: 1. T-01
```
