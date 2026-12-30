---
description: "Adds one page or route in the shape its siblings have: view, data, states, permission, text in every language, tests. An entity that is also created, edited or deleted: /add-crud-page. A shared piece: /add-component."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-page <route>

Adds one page, in the shape its siblings already have. The siblings decide everything they answer: routing entry, layout, how data is read, states, permission, text keys, lazy loading.

## Phase 1: Understand
- **Intent gate.** "Improve" goes to `/enhance-ui` (ui-ux) or `/polish`; "fix" to `/fix-bug`; "review" to `/frontend-audit`; a modal or a shared piece to `/add-component`.
- **Is it an entity's page?** (`/orders`, `/invoices`) Ask once: will it also create, edit or delete, now or soon? Yes, or unknown: stop and use `/add-crud-page`; running both gives one entity two shapes. No: go on. Print `entity scope: read-only (asked)` or `n/a`.
- **Prior-art gate.** Search by what it does, not by name. Another page already does it: stop and ask extend, replace or keep both.
- **New-dependency gate.** A package no sibling imports needs a reason and its gzipped size first. No silent install.
- Ask only for: no sibling in the area, a permission no sibling uses, state whose place no sibling answers ([`ask-policy.md`](../../../snippets/ask-policy.md)).

Read [`core-discipline.md`](../../../governance/core-discipline.md), [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), two pages of the area whole, `references/<framework>.md`, and from `ai/patterns/`: `data-fetching.md`, `i18n.md`, `rendering-strategy.md`.
A new route family (several steps, a new kind of segment, server or browser drawing) goes to `ui-architect` first, and gets an ADR.

## Phase 3: Build
- Lay it out by [`compose-a-screen.md`](../../../snippets/compose-a-screen.md): the siblings give the parts, the page's job gives the arrangement. Look at the picture and fix it, twice.
- The route entry, the page, its service method with the shared type, a store slice only if siblings share that state, keys in **every** declared language, tests (draws, loads, one action).
- Loading (same shape as the page), error with a way out, empty, forbidden.
- A server page streams a slow part that is not at the top. A public page has its own title, description, canonical, share tags and `hreflang`, and its content without script.
- A hook that reads the address or suspends has its boundary above it.

**Sibling-shape halt.** Compare with two siblings and list each gap as `closed`, `still-open` or `regressed`:
- a raw element where the project has a wrapper; the project's list or form helper not used; the HTTP client called directly;
- another file place, lazy-loading way or refetch-on-return way than theirs;
- a key missing in one language; a wrapper's default-on button left on by silence;
- no prefetch, no fixed-size loading state, or no streaming where they have it; an `unload` listener, or a `beforeunload` one outside a guard for unsaved changes.

Every gap is closed or the run is INCOMPLETE. `technical: decide`: fix once more, then list what stays open. Accepting a gap is the user's call. A `regressed` row stops the run. One sibling: compare with it and say so. None: `n/a (first page in area)`.

**Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md) with the `web` rows (`data` if a query or schema is added). A sibling that breaks a row is fixed, not copied.

## Phase 4: Validate
- Lint, typecheck and the new tests pass. `visual-check`: loading, empty, error and full, seen.
- `routing-scan` N1 to N8; `lcp-audit` with a main image; `streaming-ssr` with a slow server read; `seo-audit` when public (else `seo: n/a`); `image-optimization` or `font-optimization` when it adds one.
- Errors reach the project's error tracking as siblings' do; none configured: say so.
- `ai/modules.md` for a new area, one line in `ai/dynamic/changelog.md` and `ai/status.md`.

## Output format
The files made, one line each; the sibling mirrored; `sibling-shape: <n> gaps in / <n> closed (compared: <n>)`; each check and its result; `Status: COMPLETE | INCOMPLETE (<open gap> → <next action>)`.
