---
name: design-systems
description: "Pattern: Design System"
kind: ai-pattern
pack: ui-ux
---

# Pattern: Design System

> **Hard rule.** Feature code uses **semantic** tokens and shared components only: no raw hex, px or font, and no primitive token (`--blue-500`) where a semantic one (`--color-brand`) exists. A new token, component or exception is a change to the system, with an owner, not a line in a feature.

It prevents the **fork**: someone copies the shared Button to change one thing, and six months later there are four, with the accessibility fix in one. This page is for the code that **uses** the system. Building it is `design-system-architect`; repairing is `ui-design-sweep`.

**Use it** when several apps or teams share screens and the rules can run in CI. **Not** for a throwaway prototype, or while the shapes still change weekly.

**Before a new component or token, cite `path:line` for:** the token file, one existing component's catalog entry, the lint rule **configured in this repo**, and the decision record when a token is deprecated. Never claim "no raw hex" without the search result.

## Does it belong in the system?

| Signal | Answer |
|---|---|
| 2 or more unrelated features would use it | the system |
| one user, and a **product** reason it differs | local, built from shared parts, with the reason in a comment |
| one user, "the shared one looked a bit off" | **the fork.** Fix the shared one or add a variant |
| it needs a value with no token | ask for a token |

## Layers

Tokens → primitives (Button, Input) → patterns (Card, Modal, Table) → templates → screens. **Do not skip one:** a card made of plain `<div>`s gets no later theme, density or accessibility fix. A screen file with colour or spacing literals is the sign.

```css
--blue-500: #3366ff;               /* primitive: only the token file uses it */
--color-brand: var(--blue-500);    /* semantic: what feature code uses */
--button-bg: var(--color-brand);   /* component: inside Button only */
```

## What a shared component carries

- Typed props that do not leak the inside: no class strings, no open `style`.
- Variants and **every** state: disabled, loading and focus are the ones usually missing.
- Slots as the way to extend it.
- Keyboard, focus ring, role and name built in.
- A catalog entry with each variant and its loading, error, empty and right-to-left views.

There is one place where a component can be defined. Feature folders are not it.

## Enforcement

At least one of these, configured and cited:

- **stylelint** `declaration-property-value-allowed-list`: colours only as `var(--*)`. The most useful single rule.
- **ESLint** `no-restricted-syntax` against literals in `style={{…}}` or `:style`.
- **The utility framework's theme**, closed to the scale.
- A CI search with a committed list of exceptions.

Never cite a plugin the repo does not install.

## Forbidden

`margin-top: 13px` · `color: #3366ff`, also in a chart config that could read a token · a primitive token in feature code · inline fonts · a quick one-off Button · "we have a design system" with no rule in CI.
