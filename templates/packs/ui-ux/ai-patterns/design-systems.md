---
name: design-systems
description: "Pattern: using the design system from feature code without forking it"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Design System

> **Hard rule.** Feature code uses **semantic** tokens and shared components only: no raw hex, px or font, also in a chart config that could read a token, and no primitive token (`--blue-500`) where a semantic one (`--color-brand`) exists. A new token, component or exception is a change to the system, with an owner, not a line in a feature.

It prevents the **fork**: someone copies the shared Button to change one thing, and six months later there are four, with the accessibility fix in one. Building the system is `design-system-architect`; repairing is `ui-design-sweep`.

## Does it belong in the system?

| Signal | Answer |
|---|---|
| 2 or more unrelated features would use it | the system |
| one user, and a **product** reason it differs | local, built from shared parts, with the reason in a comment |
| one user, "the shared one looked a bit off" | **the fork.** Fix the shared one or add a variant |
| it needs a value with no token | ask for a token |

## Layers

Tokens → primitives (Button, Input) → patterns (Card, Modal, Table) → templates → screens. **Do not skip one:** a card made of plain `<div>`s gets no later theme, density or accessibility fix.

```css
--blue-500: #3366ff;               /* primitive: only the token file uses it */
--color-brand: var(--blue-500);    /* semantic: what feature code uses */
--button-bg: var(--color-brand);   /* component: inside Button only */
```

A shared component's props do not leak its inside (no class strings, no open `style`); slots extend it; disabled, loading and focus are the states usually missing.

## Enforcement

"We have a design system" with no rule in CI is a wish. At least one of these, configured and cited in this repo (never a plugin it does not install):

- **stylelint** `declaration-property-value-allowed-list`: colours only as `var(--*)`. The most useful single rule.
- **ESLint** `no-restricted-syntax` against literals in `style={{…}}` or `:style`.
- **The utility framework's theme**, closed to the scale.
- A CI search with a committed list of exceptions.
