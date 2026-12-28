---
description: "Adds one shared component in the shape its siblings have: typed props, test, story when the project has them, text in every language. Not to improve one (/enhance-ui, /polish) or for a part that loads data (/add-page)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-component <name>

Adds one shared component that looks and works as if the authors of its siblings had written it.

## Phase 1: Understand
- **Intent gate.** "Improve" goes to `/enhance-ui` (ui-ux) or `/polish`; "fix" to `/fix-bug`; "try it alone" to `component-playground`. A piece that loads data is a page's job: `/add-page`, `/add-crud-page`. Markup used once stays where it is.
- **Prior-art gate.** Search by what it does, not by name. A sibling already does it: stop and ask extend, replace or keep both.
- **New-dependency gate.** A package no sibling imports needs a reason and its gzipped size first. No silent install.
- Named by purpose: `Box`, `Wrapper`, `Container` are refused.
- Props, events and slots are read from the siblings, not asked. Print where from (`props convention: <path:line>`).
- Ask only for: no sibling in the folder, a vague name, a styling system the project lacks ([`ask-policy.md`](../../../snippets/ask-policy.md)).

Read [`core-discipline.md`](../../../governance/core-discipline.md), [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md) and two components of the folder whole. A component around an input: `ai/patterns/forms.md`.

## Phase 3: Build
The component, its test (each variant, one action, keyboard and name), its story if the project has them, as `/setup-storybook` § Stories says, with the `@import` tag. Text from keys, in **every** declared language. No data loading and no business rule inside.

**Sibling-shape halt.** Compare with two siblings and list each gap as `closed`, `still-open` or `regressed`:
- a raw element where the project has a wrapper; another way of writing components, life cycle, folder or styling;
- a key missing in one language; a wrapper's default-on part left on by silence;
- a main image with no priority hint, or an image with no size, where siblings set them;
- heavy work on every key press, filter or drag (`inp-responsiveness`, performance pack).

Every gap is closed or the run is INCOMPLETE. `technical: decide`: fix once more, then list what stays open. Accepting a gap is the user's call. A `regressed` row stops the run.

**Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md) with the `web` rows. A sibling that breaks a row is fixed, not copied.

**The first of its kind** (first dialog, date picker, menu) also gets an ADR and a read by `@accessibility-auditor` and `@design-system-guardian` (ui-ux). One not installed: `UNREVIEWED(<axis>): <name> not installed (<pack> pack)`, and the run is INCOMPLETE. Never grade it yourself.

## Phase 4: Validate
- Lint and tests pass; `visual-check` when installed; `lcp-audit` for a main image, `image-optimization` for content images, else `n/a`.
- Declare it: a `wrapper` row in `ai/declared-idioms.md` and in `.claude/_extracted-idioms.md` § Wrappers ([`decide-before-change.md`](../../../snippets/decide-before-change.md) § 10). One line in `ai/dynamic/changelog.md`.
- Three alike now exist: propose one shared shape in `ai/dynamic/learned-patterns.md`.

## Output format
Files made; the sibling mirrored; `sibling-shape: <n> gaps in / <n> closed`; each check and its result; `Status: COMPLETE | INCOMPLETE (<open gate> → <next action>)`.
