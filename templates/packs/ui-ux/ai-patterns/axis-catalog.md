---
name: axis-catalog
description: "Pattern: the 16 usability axes, when each is right, and the verb that closes a finding"
kind: ai-pattern
pack: ui-ux
---

# Pattern: The 16-axis usability catalog

> **Hard rule.** A closed list: 16 axes, 19 closure verbs. A finding on none of them goes elsewhere (§ Routing out); it never becomes a 17th axis.

It **names** a finding (which axis?) and **closes** it (which verb?), and it is the usability **floor** a design is checked against. Name a finding by its axis, not by its fix: `src/orders/Row.tsx:31 · axis tokens · #d92d20 drawn, --color-danger exists · verb consolidate-tokens`. Thresholds and steps are in `ui-design-sweep`.

| Axis | Right when | Verbs |
|---|---|---|
| **tokens** | no literal in a component | `consolidate-tokens`, `extract-token` |
| **wrappers** | a recurring shape uses its shared wrapper | `unify-component` |
| **patterns** | no shape is repeated 3 times (`THR-DRY`) without a wrapper | `extract-pattern` |
| **hierarchy** | one dominant primary action; heading levels do not skip | `normalize-hierarchy` |
| **type-scale** | every font size is a step of the scale | `apply-type-scale` |
| **rhythm** | spacing on the base (4 or 8 px) | `tighten-rhythm` |
| **density** | one per surface, chosen for its use | `simplify-density` |
| **states** | each async surface has its own empty, loading and error; never data and spinner together | `wire-empty-state`, `wire-loading-state`, `wire-error-state` |
| **contrast** | 4.5:1 text, 3:1 large text and controls, in every state and theme | `lift-contrast` |
| **focus** | a visible `:focus-visible` ring at 3:1 | `align-focus-ring` |
| **iconography** | one icon set | `unify-iconography` |
| **motion** | duration and easing from tokens; reduced motion respected | `normalize-motion` |
| **tap-target** | 24×24 px (SC 2.5.8, AA) or one of its exceptions; house target 44×44 px (SC 2.5.5, AAA) | `expand-tap-target` |
| **cta** | the main action has one place per kind of surface | `unify-cta-placement` |
| **affordance** | actions look pressable; icon-only ones have a name; disabled ones say why | `clarify-affordance` |
| **surface** | the page matches the model for its kind (list, detail, form, modal) | `normalize-surface` |

## Routing out

Architecture: `architectural-diagnosis`. Code structure: `refactoring-sweep` or `/align-recheck`. Anything else: stop and tell the person. A floor axis (contrast, states, focus) is never a creative finding.

## The companion floor

Two more floors sit beside the axes and do not change the counts:

- **Completeness of a surface** (search, sort, bulk actions, a period control): `ui-design-sweep` § normalize-surface, not `surface`.
- **Honesty of a chart** (right mark, honest scale, readable without colour): [`data-visualization.md`](data-visualization.md), checked by `chart-encoding-audit`, not `tokens`. A pie recoloured with the right tokens still has nine slices.
