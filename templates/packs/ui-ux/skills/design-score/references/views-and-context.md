# What to score, and against which product

Opened by `/ui-audit`, `/ui-crawl` and `design-score` when more than one screen is graded.

## A view, not a route

A view is anything that replaces what is drawn without changing the address. Score each one.

| Its own view | Not its own view |
|---|---|
| each tab or sub-tab panel | a tab that shows the same component with another filter value (score once, note it) |
| each wizard step | hover, focus and pressed looks |
| a dialog, drawer or sheet with its own layout | the shared confirm dialog (once for the project) |
| an empty, loading or error state that fills the view | an inline field error |
| a layout that differs by role | the same layout with fewer rows |

Dialogs are missed most: nothing draws them until someone opens them. Open every one the inventory counted. Look there for a second version of a component the project already has, and for fields and footer buttons of different heights. Never opened means `Live, unreviewed`, never clean.

## Components in their hard states, before the pages

Use the component workbench when there is one; else render each shared component in its states. One fault found here is one fix; found on nine pages it is nine rows.

| Kind | States to render (bold: pages rarely show them) |
|---|---|
| Button, segmented control | default, hover, active, disabled, **loading**, icon-only, **longest label in the longest locale** |
| Text field | empty, filled, **error with its message**, disabled, read-only, **overflowing value** |
| Table, list, cards | **empty**, loading, **one row**, **100 rows or more**, error, selection on, **all actions visible**, mobile |
| Dialog, drawer | small, **long content that scrolls**, **errors visible**, mobile |
| Badge, alert, toast | each severity, **longest text**, stacked |

## The product decides what "too dense" means

| Context | Density | Chrome | Actions | A finding when |
|---|---|---|---|---|
| `erp`, `admin` | high: a dense table is right | minimal | many, by keyboard | space goes to decoration, or a task needs extra clicks |
| `dashboard` | medium | moderate | few, drill down | every tile weighs the same, or a number has no context |
| `storefront` | low, one decision at a time | generous, pictures are the content | one, obvious | a grid reads like a spreadsheet, or something competes with buying |
| `landing` | lowest | generous | one, repeated | it reads as a feature list, or the action appears once, low down |
| `portal` | medium to low | moderate | few | it is graded as an internal admin screen |
| `mobile-web` | high per screen, low per view | minimal | one within the thumb's reach | desktop density carried over |

Take it from the routes and `_extracted-business.md`, per group of routes when a product holds several, and print which was used.
