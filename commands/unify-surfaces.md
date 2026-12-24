---
description: "Use when asked to put every table, form, header, tab bar, filter panel, button or validation in an app behind ONE shared implementation: 'unify all tables', 'every page header should look the same', 'standardise form validation everywhere', 'some pages use the shared PageHeader and some roll their own'. Picks the best existing shape, makes or extends the one wrapper (for validation, one three-part pipeline), and moves every user onto it. Not when a token, accessibility or naming rule the project has is just applied in place and the wrapper stays as it is, nor a general 'make it consistent' with no surface named (/align). Not to add what does not exist yet, such as tokens, motion or missing states (/polish), nor one mechanical accessibility class (/ui-crawl-fix)."
compatibility: Frontend stacks only - PROJECT_KIND frontend-*, mobile-web or mobile-rn; anything else stops with the command to use. Needs _extracted-idioms.md or codebase-profile.md. A browser tool makes the visual check strong; without one it is text only.
kind: command
pack: orchestration
version: 1.2.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /unify-surfaces [<scope>] [--surfaces=<list>]

Makes every surface of one kind go through one shared implementation, and removes the others. `<scope>` is a path or words; none means the whole project.

```
/unify-surfaces --surfaces=tables,filters
/unify-surfaces the orders module --dry-run
/unify-surfaces --canonical=tables=src/shared/ui/BaseDataTable.vue --keep-ad-hoc=src/marketing/**
```

**Stop first** when `PROJECT_KIND` (in a monorepo, of the member in scope) is not `frontend-*`, `mobile-web` or `mobile-rn`: an API, a schema or a `mobile-native` app goes to `/polish`, drift from a declared rule to `/align`. Neither `.claude/_extracted-idioms.md` nor `codebase-profile.md`: `/setup-project --refine`; below, read whichever is there. Checks are red: say what is red.

## The seven kinds

`--surfaces=<list>` picks some; default all. In this order, up to `--max-parallel=<N>` (3) at once where nothing depends: buttons, then headers, tabs, forms, tables, filters, then validation, which needs forms done.

| Kind | Find every one of | One shape for |
|---|---|---|
| `buttons` | `<button>`, the library's button, `<a>` styled or marked as one | variants, sizes, icon and text, loading, disabled, target size |
| `headers` | the first `h1` of each page and the actions beside it, sticky title bars | title, breadcrumb, actions, height, divider |
| `tabs` | tab components, `role="tab"`, a row of buttons that switches sections, a list of `{label, key}` | strip, active mark, badge, overflow, body |
| `forms` | `<form>`, the form library's hook or provider | field spacing, label place, columns, groups, submit row, unsaved mark |
| `tables` | `<table>`, the library's data table, hand-made rows with a header and scroll | header, paging, empty, loading, row actions, density |
| `filters` | near the top of a list: a search box with two or more selects or dates, filters kept in the URL | search, dropdowns, dates, active chips, clear all, place |
| `validation` | validate calls, schemas, error components, code reading server field errors, rule props on inputs | § Validation pipeline |

Real names come from `_extracted-idioms.md` and from what you find: follow the imports, not only the tags.

## How to run

For each kind:

1. **List every use**, with `path:line`, and group them by shape. Leave out `--exclude=<scope>`, `--exclude-consumer=<glob>`, `--keep-ad-hoc=<glob>`, and any an ADR keeps apart. Note what each does that others do not: a prop, a slot, an event, a state. That list is what the one shape must carry.
2. **Choose the one.** `--canonical=<kind>=<path>`, else the one `_extracted-idioms.md § Wrappers` names, else the most used. Two used about equally and none named: show both and ask; with `--no-iterate`, take the most used, and at a tie the first by name.
3. **Reuse before create.** A wrapper that is close is extended, never copied beside. None: take it out of the best use into the shared folder. One wrapper per kind, no extra ones on the way. In the same commit declare it in `_extracted-idioms.md § Wrappers`, where that file exists, and as a `wrapper` row in `ai/declared-idioms.md`, or the next setup drops it. Read [`core-discipline.md`](../templates/governance/core-discipline.md) first.
4. **Move every use onto it**, and delete what it replaces. The same fields send the same data, the same rows show the same content, the same buttons do the same thing, permission checks included. A use that cannot move without losing something stays, and is reported with why.
5. **Check.** Lint, types, scoped tests. List again: only the skipped ones are left, and moved + skipped = found. Compare pictures of screens you did not mean to change: one that moved undoes this kind's commit; the others go on. Look at one changed screen of each group, on a phone width too.
6. **One commit per kind**, so that one revert undoes it. Validation: the pipeline first, then the forms.

**Stop and ask** when a wrapper is part of a published library (its own ADR), or when the kind needs a base the project lacks, such as any tokens at all: `/polish` adds it first.

## Validation pipeline

Three parts, not one wrapper, and never a fourth:

1. **One way to declare rules**: a hook or composable on the form library the project already uses.
2. **One way to show errors**: a field error and a list, always in the same place, tied to the input for screen readers; one mark for a required field.
3. **One mapper** from the server's error answer to field errors, beside the API client, wired once into it.

Add all three and wire the mapper first, so that forms not moved yet still show server errors. Then move the forms one by one, removing each one's own validator, error text and server handling. At the end search for leftovers: any left, the kind is not done.

- Two form libraries: stop, choose one with `--validation-library=<name>` or an ADR.
- The API answers errors in several shapes: stop, `/polish --focus=unify-error-contract` on the API first.
- Rules that only the server knows stay there and show through the mapper. **Never invent a client rule.**

## Report

Not found and not looked at read the same, so say both.

```
## /unify-surfaces: <scope>
<kind>  one: <component>  <path>  (<extended | extracted | as it was>)  moved <n> of <n>
Moved: <path:line>  <old shape> → <component>
Skipped: <path:line>  <why>
Removed: <path>
Halted: <kind>  <why>
Looked at: <n> files · N/A <n> (<why>) · not looked at <n> (<why>)
Tests: <n>/<n>    Screens not meant to change: <same | which moved | not compared>
Not validated: <what did not run>
Risks: <…>
Revert: git revert <commit of the kind>
## Actionable next steps
```

Every skipped use has its own line. Next steps: one ready command for each skipped use, halted kind and open choice, in a bash block. Saved as `ai/unify-surfaces/final-report.md`.

## Flags and rare cases

The sheet is [`unify-surfaces-full.md`](../templates/snippets/unify-surfaces-full.md) (in `.claude/templates/snippets/`, else `~/.claude/templates/snippets/`). Open the one section named.

| The call | Read there |
|---|---|
| any run that changes code | *Files* |
| `--status` `--resume` `--reset <kind>` `--refresh` `--re-audit` `--ignore-ledger` `--restart` `--surface-blockers` | *A run over several days* |

`--dry-run` prints the list, the chosen shape and the number to move, no edits. `--allow-dirty` accepts uncommitted work.
