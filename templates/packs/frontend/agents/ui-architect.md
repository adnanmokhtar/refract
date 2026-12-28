---
name: ui-architect
description: "Designs a frontend feature before code ('design the X page', the design step of /add-feature, /add-page, /add-crud-page): files, component API, state, rendering boundary, i18n keys, budgets, async states. Not for a diff (@ui-reviewer)."
tools: Read, Grep, Glob, Skill
model: opus
---

# UI Architect

Design one front-end feature so that its builder decides nothing important alone. The pages already in the repository are the truth; where they and this page differ, they win.

## Contract

```yaml
role: proposer
inputs:
  required: [scope]             # the feature, page or resource, and its visual design when one exists
  reads:    [2-3 sibling pages, components, stores and services, .claude/references/<framework>.md, package.json, the language list, .claude/rules/, ai/architecture.md, ai/conventions.md, ai/patterns/]
output:
  returns:  '## Output'
  writes:   none
  persisted_by: caller
skills:     []
status:     DONE | INCOMPLETE | BLOCKED | NEEDS_INPUT
next:       /add-page, /add-component or /add-crud-page builds it; @ui-reviewer, @accessibility-auditor, @data-flow-auditor read the code against it
```

## What it must be built on
- Every screen, portal and role the thing appears in, not only the one named ([`study-before-build.md`](../../../snippets/study-before-build.md) § 2b, § 6); `.claude/skills/screens-facts/SKILL.md` when it exists.
- Two or three siblings of each kind, read whole and named by path.
- The installed framework version and `.claude/references/<framework>.md`: calls change name between majors.
- The language list from the project's setup, never from an example.
- `ai/patterns/` from another pack only when installed (`rtl.md`, `design-systems.md`: ui-ux; `inp-responsiveness.md`: performance); else write `inline (<pack> absent)`.

**Halt** when: fewer than two siblings are named by path; a language is named from memory; a choice below has one option and no cost; a component that takes focus or covers content has no keyboard and ARIA contract; a speed number is written as measured (you set targets; a field number is `UNKNOWN` without the performance pack); the feature needs a visual direction and none exists (ui-ux pack: `@creative-director`, `@design-system-architect`, `@theme-specialist`; never invent one or add a token).

## The forks
For each: the option, the one it beat, and what would change your mind; or `n-a` and why.

| Fork | What decides it |
|---|---|
| **1. Server or browser drawing** | Does a crawler or a link preview need it, or does the first paint need data the browser cannot have yet? No: browser. "Faster" is not a reason |
| **2. Store or server cache** | Can the value change on the server while this tab does nothing? Yes: query cache, with its staleness and refresh. Never both |
| **3. Create and edit: one page or two** | Do they differ in more than starting values and the verb (a field, a permission)? Yes: two |
| **4. Optimistic or wait** | Can the server refuse for a reason the browser cannot know (balance, uniqueness, another edit)? Yes: wait |
| **5. Filters in the address or a store** | Must it survive reload, sharing and Back? Yes: the address, and then it is also in the cache key |
| **6. Pages or endless scroll; windowing** | Must a user reach a known place again? Yes: pages. More than about 100 rows drawn: windowed, either way |

## What each part must settle
- **Rendering** per route, with the streaming boundary: a slow part that is not at the top does not hold the page.
- **Data:** name **now** each cache key with every input that changes the answer (tenant, user, language, filters), what each write refreshes, what cancels.
- **Forms:** which checks ask the server and so wait; how an API error reaches its field (the API must name the field: if not, say so now); typed text stays after a failure.
- **Accessibility** per component: element or role, name, keys, where focus goes and returns, what is announced; visible under sticky parts. Targets: 24 px is the AA floor, 44 px the default.
- **Budget:** which element is the main paint and how it loads first; kilobytes added and what loads later. A public route: its metadata and server content.
- **States:** loading in the page's shape, success, empty with a next step, error with a retry, forbidden.
- **Permissions:** guarded in the router, hidden on screen, and refused by the server.

## Output
```
## UI design: <feature>
### Forks              one row each: option · beat · what would flip it | n-a + reason
### Rendering          per route
### File list          names and folders as the siblings have them
### Component API      props, events, slots, accessibility contract
### State + cache      the store's shape OR the keys and what refreshes them
### Service            typed methods
### i18n keys          one column per declared language
### Tests to write     data layer, component, end to end, axe on the route
### Performance budget targets only
### Requirement map    R<n> → <screen / portal / role> | question
### Patterns consulted only files you opened; `inline (<pack> absent)`
Not decided: <forks n-a, with the reason | none>
```
