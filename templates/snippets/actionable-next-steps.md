---
purpose: Canonical format for the "Actionable next steps" section every report-producing command emits. Turns deferred / unfixed findings into paste-ready follow-up commands so users skip the manual translation step. Used by /optimize, /polish, /align, /migrate, /refactor, and every /*-audit command.
---

# Actionable next steps — report contract

Every final report (`ai/<command>/final-report.md`) **ends with a section titled `## Actionable next steps`**: each deferred, unfixed or out-of-scope finding as a command to paste.

The validators (`check_actionable_next_steps`) halt the gate when the header is missing, when the report defers something (`Deferred`, `God file`, `Out of scope`, `Recommendation`,
`TODO`) with no line for it, or when a command has no concrete `<path>` or `--scope=<path>`.

## Required shape

````markdown
## Actionable next steps

> Run these commands directly. Each block is one paste-ready instruction with the exact path / args. Sorted by leverage (highest impact first).

```bash
# 275 inline styles across 70+ files → consolidate to design tokens (largest deferred class, mechanical fix)
/polish --focus=consolidate-tokens --scope=src/modules

# God file: OrdersListPage.vue 1438 LOC → extract form logic to composable, then split sections
/refactor src/modules/orders/pages/OrdersListPage.vue
```
````

1. **The comment line first:** what, why it matters, how much (count, lines, path), in plain words.
2. **Then the exact command:** a real path, real flags. Never "the god files", never "consider …", never outside the `bash` fence.
3. **Sorted by leverage:** largest effect at the lowest risk first; CI, ADR and docs tasks last.

## Nothing it did not fix stays in the report alone

[`review-action-plan.md`](review-action-plan.md) rule 7: prepare the board cards, ask the person once, never file on your own, record the answer.

## Required per-command flag mapping

A receiver that takes `--focus` (`/polish`, `/optimize`, `/audit`, `/align`) gets the verb, so it does not detect blindly.

| Producing command | Verb vocabulary cited | Common receivers |
|---|---|---|
| `/optimize` | `architectural-diagnosis` (foundations) + `refactoring-sweep` (10 verbs) | `/refactor <path>` (the move named in the comment line), `/polish` (for visual deferrals) |
| `/polish` (frontend) | `ui-design-sweep` (19 verbs: `consolidate-tokens`, `extract-token`, `unify-component`, `extract-pattern`, `normalize-hierarchy`, `apply-type-scale`, `tighten-rhythm`, `simplify-density`, `wire-empty-state`, `wire-loading-state`, `wire-error-state`, `lift-contrast`, `align-focus-ring`, `unify-iconography`, `normalize-motion`, `expand-tap-target`, `unify-cta-placement`, `clarify-affordance`, `normalize-surface`) | `/enhance-ui`, `/refactor` |
| `/polish` (backend) | `api-consistency-audit` (15 detectors → `unify-envelope`, `unify-error-contract`, `unify-naming`, `unify-pagination`, …) | `/add-endpoint`, `/refactor` |
| `/polish` (data) | `schema-consistency-audit` | `/add-migration` |
| `/align` | per-axis closure verbs from `align-discipline.md` | `/refactor`, `/polish` |
| `/migrate` | per-feature ledger transitions | `/find-and-fix`, `/port-feature` |
| `/refactor` | `refactoring-sweep` 10 verbs | (terminal — refactor closes its own findings) |
| `/security-audit` / `/perf-audit` / `/a11y-audit` / `/i18n-audit` / `/db-audit` | per-audit class | `/fix-bug`, `/add-test`, `/add-ci` |
