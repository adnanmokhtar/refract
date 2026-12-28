---
name: _template
description: "Pattern: <Pattern Name>"
kind: ai-pattern
---

# Pattern: <Pattern Name>

<one-paragraph: what + when + what problem it solves>

## Context

The signals and the scale that call for it.

## Problem

The concrete failures that show up in real code without it.

## Solution / structure

Diagram, key components, invariants.

```
<diagram>
```

## Worked example

Real, near-runnable code from this project's stack, never pseudocode.

```ts
// Full working example
```

## Variants

The 2-4 ways it bends to different constraints, if any.

## Trade-offs

### Pros
- ...

### Cons
- ...

### When NOT to use
- <case 1>
- <case 2>

## Common mistakes

- <mistake>: <why wrong> → <fix>
- <mistake>: <why wrong> → <fix>

## Testing

The invariants the tests enforce.

## Operational concerns (optional)

Under load, failure and rollout.

## Migration path (if retrofitting existing code)

The steps, one at a time.

## References

- ADR-<NNNN> if this pattern was decided as a formal ADR
- Related patterns: <links>
- Canonical sources: Fowler / Microservices.io / OWASP / etc.

---

**Using this template:** copy it to `ai/patterns/<pattern-name>.md`. A pattern says HOW; `.claude/rules/` says MUST. The worked example is worth the most; "When NOT to use" is never left out.
