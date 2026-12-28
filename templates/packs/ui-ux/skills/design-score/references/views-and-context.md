# What to score, and against which product

## A view, not a route

A view is anything that replaces what is drawn without changing the address. Score each one.

| Its own view | Not its own view |
|---|---|
| each tab or sub-tab panel, each wizard step | the same component with another filter value (once, noted) |
| a dialog, drawer or sheet with its own layout | the shared confirm dialog (once for the project) |
| an empty, loading or error state that fills the view | an inline field error; hover, focus and pressed looks |
| a layout that differs by role | the same layout with fewer rows |

Dialogs are missed most: nothing draws them until someone opens them. Open every one the inventory counted. Look there for a second version of a component the project already has, and for fields and footer buttons of different heights. Never opened means `Live, unreviewed`, never clean.

## Components in their hard states, before the pages

In the component workbench, or rendered by hand. One fault found here is one fix; found on nine pages it is nine rows. What pages rarely show:

- **Button:** loading, icon-only, the longest label in the longest locale.
- **Text field:** error with its message, read-only, a value that overflows.
- **Table, list, cards:** empty, one row, 100 rows or more, selection on, all actions visible.
- **Dialog, drawer:** long content that scrolls, errors visible, mobile.
- **Badge, alert, toast:** longest text, stacked.

## The product decides what "too dense" means

| Context | Density | Actions | A finding when |
|---|---|---|---|
| `erp`, `admin` | high: a dense table is right | many, by keyboard | space goes to decoration, or a task needs extra clicks |
| `dashboard` | medium | few, drill down | every tile weighs the same, or a number has no context |
| `storefront` | low, one decision at a time | one, obvious | a grid reads like a spreadsheet, or something competes with buying |
| `landing` | lowest | one, repeated | it reads as a feature list, or the action appears once, low down |
| `portal` | medium to low | few | it is graded as an internal admin screen |
| `mobile-web` | high per screen, low per view | one within the thumb's reach | desktop density carried over |

Take it from the routes and `_extracted-business.md`, per group of routes when a product holds several, and print which was used.
