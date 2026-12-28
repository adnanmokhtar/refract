---
description: "Scaffold list + create + edit + delete pages for one entity end-to-end."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-crud-page <entity>

Adds the list, create, edit and delete of one entity, in the shape its siblings already have. Two gates come before any copying: what the entity holds, then whether it is an ordinary list and form.

## Phase 1: Understand

### Data-sensitivity gate (runs first)
Read the type or schema **field by field**, not the entity's name. Does a field hold a credential, a payment instrument, a government or tax number, a health or biometric record, or another service's access token?

**Yes: those fields never get an ordinary input.** A value the form never receives cannot be logged, replayed, cached or leaked.

| Part | Instead |
|---|---|
| Create | the provider's own hosted or tokenised field, or a direct signed upload; the project stores the token only |
| Edit | only the harmless fields (label, address, default flag); the sensitive one is replaced, never patched |
| List, search, export | only what the provider lets you show (brand and last four); never a column, filter, tooltip or export cell |
| Delete | revoke at the provider first, then delete here |
| Tests | the provider's test tokens; no real-looking value in a fixture, snapshot, log or analytics event |

Print `data-sensitivity: <class>: create via <provider primitive>; editable subset = <fields>; non-renderable = <fields>`, or `none`.
**Stop and send to `/add-feature`** when the project has no such provider field, or the entity cannot live as create, edit and delete (a secret that is only rotated). Name the field and the reason. A sibling that already takes the value is a fault to report, not a shape to copy.

### The other gates
- **Not ordinary:** steps, a board, drag and drop: `/add-feature`. An API with no create, update or delete: stop, `/add-feature` first.
- **Prior-art gate.** Search by what it does. A page already manages this entity: stop and ask extend, replace or keep both.
- **New-dependency gate.** A package no sibling imports needs a reason and its gzipped size first. No silent install.
- **Sibling census:** count the same kind of page in this area. **0:** ask once for page or dialog, paging side, form and table library. **1:** copy it and name it. **2 or more that agree:** copy them. **That disagree:** for each point take the newest
  (`git log -1 --format=%cI -- <path>`) and print `sibling divergence: <point> (<old> vs <new>) → <newest>`.
- **One of many:** is a field true for one row only (default, primary, active)? Each yes is its own action.

## Phase 2: Read
[`core-discipline.md`](../../../governance/core-discipline.md), [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), one sibling bundle whole, the API contract, the permission guard, the text setup, `ai/patterns/forms.md`, `list-virtualization.md`; `auth-session-client.md` when the first gate fired.
The first such page in an area, a new shared wrapper or a sensitive entity: `ui-architect` first, an ADR, and `@ui-reviewer`, `@accessibility-auditor`, `@i18n-auditor` after.

## Phase 3: Build
- **List:** sort, filter, search, row actions. Paged by the server unless it can never pass 1,000 rows; windowed past about 100 visible rows. Rows prefetch the detail as siblings do. A table has a caption or name, `scope` on its headers and `aria-sort` on the sorted one.
- **Form:** the project's form library and wrapper, the API's own rules, server errors placed on their fields.
- **Delete:** confirmed or undoable, and **refused with the reason** when something live needs the row (a 409, a `can_delete` flag, a count). The API gives no such sign: print `delete-dependency check: unavailable`.
- **Store and service:** `list`, `getOne`, `create`, `update`, `remove`, plus one action per "one of many" field, which settles **both** rows.
- **Routes and buttons** both carry the permission. Keys in **every** declared language. Loading (fixed size), empty, error, forbidden.
- **Tests:** list, valid and invalid form, delete allowed and refused, each extra action.

**Sibling-shape halt.** Compare with the siblings and list each gap as `closed`, `still-open` or `regressed`:
- a raw element, own list or form state, or a direct HTTP call where the project has a wrapper or helper; another form or table library;
- optimistic changes where siblings have none, or none where they have them; another way of refetching on return;
- a key missing in one language; a default-on button left on by silence; a permission on the route and not on the button;
- no prefetch, no fixed-size loading, no windowing where they have it; no table semantics;
- a sensitive value on any surface of the project; "make default" done as an update of one row; a delete that ignores the API's refusal.

Every gap is closed or the run is INCOMPLETE. `technical: decide`: fix once more, then list what stays open. Accepting a gap is the user's call. A `regressed` row stops the run. No sibling: `n/a (first CRUD in area)`, never a pass.

**Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md) with the `web` rows (`data` if a query or schema is added). A sibling that breaks a row is fixed, not copied.

## Phase 4: Validate
- Lint, typecheck, tests. Sensitive entity: search the new files for its field names; none in an input, column, filter, fixture, log or event.
- `routing-scan` N1 to N8 on list to detail; `streaming-ssr` when a server list is slow.
- Errors reach the project's error tracking as siblings' do; none configured: say so.
- `ai/modules.md`, one line in `ai/dynamic/changelog.md` and `ai/status.md`. Three entities alike: propose `ai/patterns/crud-page.md`.

## Output format
`data-sensitivity`, `sibling census` and `divergence` lines; files, routes, actions, keys × languages, tests; `sibling-shape: <n> gaps in / <n> closed (compared: <n>)`; `delete-dependency check`; each check and its result; `Status: COMPLETE | INCOMPLETE (<open gap> → <next action>)`.
