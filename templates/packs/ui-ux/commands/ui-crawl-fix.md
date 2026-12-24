---
description: "Use when a /ui-crawl report exists and the same mechanical faults repeat across routes: buttons with no name, labels not tied to fields, unsafe raw HTML, raw library controls, fixed text. Fixes each class once in the shared component, one commit per class, then crawls again to prove it. Contrast in a token goes to /polish; faults that need judgement go to a person."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /ui-crawl-fix [<class>]

A crawl report is mostly a few faults repeated a thousand times. Fix the shared component, not the thousand places. Frontend only. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

**Flags:** `<class>` (`button-name`, `label`, `unsanitized-html`, `translations`, `raw-component`) · `--module=<name>` · `--dry-run` (show the edits) · `--plan` (write them to `.claude/plans/`; [`plan-flag.md`](../../../snippets/plan-flag.md)) · `--safe-only` (no question for `button-name`, `label`, `noopener`) · `--verify` · `--no-commit`.

## What it fixes

Component and helper names come from `.claude/_extracted-idioms.md § Wrappers`, else `codebase-profile.md` or `ai/conventions.md`. **A role with no named owner halts its row; never invent one:** `/setup-project --refine` when the code has it, `/unify-surfaces` or `/add-component` when it does not.

| Fault | Fix | Verb |
|---|---|---|
| Icon-only button with no name, in the shared row or table actions | take the name from the translation key the project **already has** for that action. No key: new text, `/frontend-fix` | `replace-with-shared` |
| Label not tied to its field | the shared field component gives its input the `id` its label points to | `replace-with-shared` |
| Raw library dialog, select or multiselect in a page | the project's own component. Changes pixels, so it always asks | `replace-with-shared` |
| Raw HTML with no cleaning (`v-html`, `dangerouslySetInnerHTML`, `[innerHTML]`, `{@html}`) | the project's cleaning helper, with a test | `add-validator` |
| Text written per language in code (`{ en: '', ar: '' }`) | the project's own translation helper | `replace-with-shared` |
| `target="_blank"` with no `rel` | the shared link component. None: `/security-fix` | `replace-with-shared` |
| Empty `catch {}` | the project's error handler. Read each one first; some are meant | `replace-with-shared` |

**Not fixed here:** contrast whose root is a token's value (a visible change everywhere: print the token, its uses and both ratios, and send it to `/polish lift-contrast`, which needs a named approval) · a dialog that did not open · a page that did not load · 5xx · sideways scroll · skipped heading levels · wrong parent or child roles. List them for a person.

## Flow

1. **Check:** the report exists and is under 24 hours old, else `/ui-crawl`. The working tree is clean (not for `--dry-run` or `--plan`; never `git stash`). **Copy the old side first:** `ui-crawl-findings.json` to `ui-crawl-findings.pre-fix.json`, and `tests/crawl/.screenshots/` to `.screenshots-pre-fix/`. The next crawl overwrites both. Read `.claude/rules/align-discipline.md` when installed; else the rules below hold.
2. **Group** by class: the file to change and how many places it closes. Ask before editing, unless `--safe-only` or [`ask-policy.md`](../../../snippets/ask-policy.md) lets you decide.
3. **Fix** one class: the smallest change in the shared file that serves every caller. **Every translation key you use exists in every shipped locale;** else halt the row, because a raw key would be read aloud. Types, lint, the component's tests. Commit: `fix(<class>): <verb> <component> — closes <N> findings across <M> routes`.
4. **Prove:** crawl the affected modules again and compare with the saved old side. Every targeted finding is gone, nothing new appeared, no raw key (`SETTINGS_MENU`, `actions.edit`) in a name or on screen. For pixel changes compare pictures: `rendered: VERIFIED (<N> routes)` or `rendered: SKIPPED — visual regression NOT verified`.
   Still there: halt the row, `ai/align/halts/<id>.md`. Something new: revert that commit and say so.
5. **Log** to `ai/audits/ui-crawl-fix-log.md`.

**Rules:** one class, one commit, with the routes and counts it closes. No new abstraction. Never edit a token's value. Tests stay green, coverage does not drop.

## Output

```
[fix] triage:
  - color-contrast: 778 / 79 routes → ROUTED /polish lift-contrast ($gray-500, 4.29:1 on #fff)
  - button-name: 347 / 22 routes → CrudActions.vue
  - label: 338 / 38 routes → FormField.vue
  - 7 dialogs that do not open → a person
[verify] label: 338 → 0 ✓ · button-name: 347 → 0 ✓ · raw keys: 0 · rendered: VERIFIED (22 routes)
[fix] 2 commits. 685 of 1463 closed; 778 routed.
Standards gate: …
```

The gate: [`standards-gate.md`](../../../snippets/standards-gate.md).
