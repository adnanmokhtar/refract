---
description: "Use when someone wants a design to look at before any code and does not know which command that is: asks one question (inside our design system, or free of it), runs the test that tells a page fault from a look fault, and starts the right command so that a drawing is approved before anything is built. Writes nothing itself. Not when you already know the command, nor for a general request (/do)."
kind: command
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# /design-first <scope>

One door for "I want a design", with one promise: nothing is built before someone approved a picture. It writes nothing; it routes. The map is [`ui-sweep.md § The ui-ux command map`](ui-sweep.md), and it wins over this page.

**Flags:** `--source=system|independent` (the answer, given early) · `--no-canvas` (you are the only approver) · `--plan` (print the route and stop; [`plan-flag.md`](../../../snippets/plan-flag.md)).

## Ask this, always

> Does this surface stay inside the design system we already have, or may it leave it?
> **`system`**: our tokens, components and density, exactly.
> **`independent`**: free of the repo, such as a landing page or a new product.

This is a permission, and only the product's owner holds it. Never infer it: a "new" screen in an existing app is nearly always `system`.

## Run this, never ask it

[`redesign.md § Phase 1`](redesign.md), the language-or-composition test, from a picture of today and the token file. It is a diagnosis: the person cannot answer it. Print the verdict.

## Route

| Source | Situation | Go to |
|---|---|---|
| either | the ask is to **impress**: premium, award-level, "wow", in any language | `/art-direct <scope> --studio` (with `--reimagine` when `independent`). This wins over the test: the other routes give a clean page, which is not what was asked |
| `system` | exists; the test says composition | `/redesign <scope> --canvas` |
| `system` | exists; the test says language | `/art-direct <scope> --canvas` |
| `system` | does not exist yet | `design-canvas` with `$SOURCE=system`, then `/add-feature`, naming the canvas as its reference |
| `independent` | a URL or picture was given | `/clone-design <ref>` (`/art-direct` ignores a URL) |
| `independent` | "show me what is out there" | [`design-system-catalog.md`](../references/design-system-catalog.md): shortlist three or four, `design-canvas` draws **the same screen** in each, the chosen one through `/clone-design`. Nobody can choose from adjectives |
| `independent` | nothing to start from | `/art-direct <scope> --reimagine --canvas` |

Several surfaces: route once per feature, one canvas each. Then step aside: the command you start owns its own gates and questions.

**Halt:** a repo with no user interface and a `system` ask. `independent` routes need no project at all.

**Never:** edit a file because "it is small", skip the canvas without `--no-canvas`, or use the catalogue to fill `/art-direct`'s three directions.

## Output

```
source: system (you said) · language-or-composition: composition (Q1 no · Q2 1/5 · Q3 no)
→ /redesign orders/list --canvas
```
