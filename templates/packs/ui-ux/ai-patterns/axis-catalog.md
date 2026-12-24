---
name: axis-catalog
description: "Pattern: the 16-axis UI/UX usability catalog — detection heuristic and closure verb per axis"
kind: ai-pattern
pack: ui-ux
---

# Pattern: The 16-axis usability catalog

> **Hard rule.** A closed list: 16 axes, 19 closure verbs. A finding on none of them goes elsewhere (§ Routing out); it never becomes a 17th axis.

Use it to **name** a finding (which axis?) and to **close** it (which verb?). It has two jobs; keep both: the map `ui-design-sweep` closes against, and the usability **floor** that `creative-director`, `/art-direct`, `/redesign`, `/enhance-ui` and `ux-reviewer` check a design against. 19 is not 16 because `tokens` has two verbs and `states` three. `ui-principles.md § Axis catalog` holds only the names.

## The catalog

| Axis | Right when | Verbs |
|---|---|---|
| **tokens** | colours, spacing, radius, shadow, type and motion come from `_extracted-idioms.md § Tokens`; no literal in a component | `consolidate-tokens`, `extract-token` |
| **wrappers** | a recurring shape uses its shared wrapper, not raw markup | `unify-component` |
| **patterns** | no shape is repeated 3 times (`THR-DRY`) without a wrapper | `extract-pattern` |
| **hierarchy** | one dominant primary action per screen; heading levels do not skip; prominence 80 or more | `normalize-hierarchy` |
| **type-scale** | every font size is a step of the scale | `apply-type-scale` |
| **rhythm** | margins, padding and gaps are multiples of the spacing base (4 or 8 px) | `tighten-rhythm` |
| **density** | one density per surface, chosen for its use (admin compact, marketing comfortable) | `simplify-density` |
| **states** | each async surface has its own empty, loading and error state; never data and spinner together | `wire-empty-state`, `wire-loading-state`, `wire-error-state` |
| **contrast** | text 4.5:1, large text and controls 3:1, in every state and theme | `lift-contrast` |
| **focus** | a visible `:focus-visible` ring at 3:1; never `outline: none` alone | `align-focus-ring` |
| **iconography** | one icon set | `unify-iconography` |
| **motion** | duration and easing from tokens; `prefers-reduced-motion` respected; `transform` and `opacity` | `normalize-motion` |
| **tap-target** | AA floor: 24×24 px, [SC 2.5.8](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html), or one of its exceptions. House target on mobile: 44×44 px (48dp), which is [SC 2.5.5](https://www.w3.org/WAI/WCAG22/Understanding/target-size-enhanced.html), AAA | `expand-tap-target` |
| **cta** | the main action has one place per kind of surface | `unify-cta-placement` |
| **affordance** | actions look pressable; icon-only ones have a name; disabled ones say why | `clarify-affordance` |
| **surface** | the page matches the model for its kind (list, detail, form, modal) | `normalize-surface` |

Example of a named finding: `src/orders/Row.tsx:31 · axis tokens · #d92d20 drawn, --color-danger exists · verb consolidate-tokens`.

## Routing out

Architecture: `architectural-diagnosis`. Code structure: `refactoring-sweep` or `/align-recheck`. Anything else: stop and tell the person.

## The companion floor

Two more floors sit beside the axes. They do not change the counts.

- **Completeness of a surface:** does a table have search, filter, sort, bulk actions; does a dashboard have labels, a period control? `ui-design-sweep` § normalize-surface.
- **Honesty of a chart:** right mark, honest scale, readable without colour. [`data-visualization.md`](data-visualization.md), checked by `chart-encoding-audit`. A pie recoloured with the right tokens still has nine slices.

## Common mistakes

- Naming a finding by its fix. The axis is `tokens`; "swap the hex" is the verb.
- Filing a missing period control under `surface`, or a dishonest chart under `tokens`: they belong to the companion floors.
- Reporting a floor axis (contrast, states, focus …) as a creative finding.
