# The frontend part of design.md

Fill every table; "none" is an answer. The rows show the shape only.

```
## Feature: <name>

### Routes
| Path | Component | Layout | Auth | Roles |
|---|---|---|---|---|
| /orders/new | NewOrderPage | DefaultLayout | required | member |

### Components (new)
| Name | Path | Client or server | Props | Used by |
|---|---|---|---|---|

### State
| Concern | Where |
|---|---|
| Form values | the form hook in OrderForm |

### Server interactions
| Action | Endpoint | Mode | Cache, and what a write refreshes |
|---|---|---|---|

### i18n keys (new)
| Key | <one column per language> |
|---|---|

### A11y notes
Label and error link per field; what a submit announces; where focus goes on open, close and error; tab order.

### Tests
| Layer | File | Cases |
|---|---|---|

### Open questions
<what you had to assume>

## State matrix
Surfaces:
- `new-order`: app/orders/new/page.tsx, components/orders/OrderForm.tsx

| Surface | State | Source | Expected (message · action · focus) | Proof |
|---|---|---|---|---|
| new-order | loading | AC-001 | skeleton, aria-busy · — · — | components/orders/OrderForm.stories.tsx#Loading |
| new-order | error | AC-003 | "Couldn't load products" · Retry · focus on Retry | e2e/orders/new.e2e.ts::products error shows retry |
| new-order | pending-submit | AC-004 | "Placing order…" · submit disabled · inputs kept on 500 | components/orders/OrderForm.test.tsx::one order per double click |
| new-order | offline | n-a | n-a — <why it cannot happen here> | — |
```

One row per state `THR-UI-STATES` requires. `## State matrix` stays an h2: `state-matrix-lint.py` reads the first one in `ux.md`, else `design.md`. Lint it with `--phase=design` before the design closes (a test named but not written passes then); gate G12 lints it again at the end, when every proof must exist.
