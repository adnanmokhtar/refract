---
description: "Use when asked to polish, finish or tidy a surface that works but feels unfinished: 'polish the dashboard', 'polish the API surface', 'our API returns camelCase on some endpoints and snake_case on others', 'our error shape is different everywhere', 'pagination is inconsistent', 'the dashboard works but still feels unfinished'. Adds the finish the project lacks: missing states and hierarchy on screens, one envelope and error shape on an API, one schema convention, platform conventions on mobile. Not for tokens or rules that already exist (/align), nor one surface type behind one shared implementation (/unify-surfaces). A bare 'pre-launch sweep' is shared with /audit: ask which is meant. Not one screen with variants to pick (/enhance-ui), nor a read-only review (/design-review)."
compatibility: Needs PROJECT_KIND. Web works best with a browser tool, an API with an OpenAPI spec, a schema with its migrations; without one the pass is narrower, not blocked.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /polish [<scope>]

Gives existing surfaces the finish they lack, without changing what they do. `<scope>` is a path or words; none means the whole project, one surface at a time.

```
/polish the dashboard --direction="cleaner padding, stronger CTA"
/polish the orders endpoints --focus=unify-pagination
/polish --plan | --dry-run | --status
```

**`/align` puts back what the project already has; `/polish` adds what it lacks.** A raw colour whose token exists goes to `/align`. Responsive and dark-mode work goes to `/enhance-ui` when the ui-ux pack is installed, else name it as left.

## How to run

1. **Kind and scope.** `PROJECT_KIND` from `.claude/_extracted-codebase.md`, else what `codebase-profile.md` or the manifests show (`--stack=<override>` forces it); in a monorepo, the kind of the member in scope. Still unknown: stop, `/setup-project --refine`. List every surface in scope: pages, dialogs, charts and tables; endpoints; tables and migrations; screens. Read the project's conventions: `_extracted-idioms.md`, `ai/conventions.md`, `ai/api-conventions.md`, `ai/schema-conventions.md`, and two finished siblings: they say what "finished" means here.
2. **Look freely, first.** Go through each surface as its user (open it when a browser is there; else read its code) and note everything unfinished, with `path:line`. Take the starting picture: screenshots, the OpenAPI file, the schema, or screens per platform.
3. **Then ask the questions of its kind below**, for what you did not see. `--focus=<list>` takes the verbs below.
4. **Refute.** Drop a note only when a rule, comment or decision says it is meant, or a whole group of siblings does it. A mix is drift; one shape everywhere is not, whichever it is.
5. **Step 4.5: a base the project lacks.** A fix needs a token set, API envelope, error shape, API naming or schema naming that is defined nowhere, or that the code does two ways: ask first. Sheet § *Step 4.5*. The other fixes go on.
6. **Fix, one commit per finding**: shared things first, then their users. In parallel up to `--max-parallel=<N>` (4) on separate surfaces. Use the named verb and the project's own helper. Data fixes may share one migration.
7. **Check** after each: lint, types, scoped tests, and that the same question no longer finds it. Then what must not get worse:
   - web: accessibility, bundle size, screens you did not mean to change (undo a fix that moves one)
   - API: contract tests, zero breaking changes in the OpenAPI diff
   - data: the migration goes back down, on a filled copy
   - mobile: each platform starts and shows the screen
8. **A look to choose** (web, only when a surface is weak as a whole and `--no-iterate` is not set): three variants by `design-iterate`, the person picks; no pick, the plain clean-up stays.

**Stop and ask:** a breaking API change, or a migration that cannot be undone. Each needs the person's yes and an ADR. A rename keeps the old name working through a deprecation period (API) or a dual-read period (data). Running a migration on real data is the person's.

## Frontend

Skill `ui-design-sweep` (ui-ux pack) says how each of the 19 verbs is done and proved.

- **States**: does each list, form, chart and table show empty, loading and failed? A chart with no rows is not a blank canvas. `wire-empty-state` `wire-loading-state` `wire-error-state`
- **Hierarchy**: is the main thing first, with one main action in the usual place? `normalize-hierarchy` `unify-cta-placement`
- **Type, spacing, density**: off the scale, crowded, uneven? `apply-type-scale` `tighten-rhythm` `simplify-density`
- **Repeated values or pieces with no shared home yet**: `extract-token` `extract-pattern` `consolidate-tokens` `unify-component`
- **Reading and reaching**: contrast, a visible focus ring, target size, does a pressable thing look pressable? `lift-contrast` `align-focus-ring` `expand-tap-target` `clarify-affordance`
- **Icons, motion, cards**: one family, one tempo, one surface style? `unify-iconography` `normalize-motion` `normalize-surface`

**Two places a sweep misses.** Library controls (date pickers, selects, toggles) keep the library's look until their inner parts are overridden: tokens do not reach them. Charts keep colours, grid, legend and tooltip in their own settings. Finish both.

## Backend

Skill `api-consistency-audit` (backend pack). Do all endpoints agree on:

- the answer's shape, the error's shape and codes: `unify-envelope` `unify-error-contract`
- field case, paging, version, sign-in header: `unify-naming` `unify-pagination` `unify-versioning` `unify-auth-header`
- a repeat-safe key on writes, where the project asks for one; rate-limit headers: `add-idempotency-key` `unify-rate-limit-headers`
- log fields, metric names, trace spans: `unify-log-fields` `unify-metric-names` `unify-trace-spans`
- timeouts and retries, with a reason where they differ: `unify-timeout-policy` `unify-retry-policy`
- the spec: every endpoint there, with an example: `add-openapi-doc` `add-endpoint-example`

## Data

Skill `schema-consistency-audit` (database pack). Do all tables agree on:

- column, index and key names: `unify-column-naming` `unify-index-naming` `unify-fk-naming`
- the type for one idea, and whether it may be empty: `unify-type-choice` `unify-nullable`
- time columns and their zone: `unify-timestamp-cols` `unify-timezone`
- who and when, and soft delete, where the convention wants them: `add-audit-fields` `add-soft-delete`
- charset, collation: `unify-charset` `unify-collation`
- migrations that go back down: `unify-migration-pattern`

## Mobile

All of Frontend, with `mobile-a11y-scan` for accessibility (web tools prove nothing on a native screen), plus `platform-conventions-audit` (mobile pack):

- does each platform keep its own navigation, sheets, back gesture and press feedback, predictive back on Android 16 included? `apply-platform-spec`
- its own icons and typeface: `unify-platform-icon` `apply-platform-typography`
- haptics where the app uses them: `add-haptic-feedback`
- notch, home bar, edge to edge (Android 15 and later): `respect-safe-area`

A navigation fault that is a bug (leaving during build, sign-in left on the back stack) goes to `/mobile-fix`, when the mobile pack is installed, else `/fix-bug`.

## Report

```
## /polish: <scope>   <kind>
Looked at: <n> surfaces · N/A <n> (<why>) · not looked at <n> (<why>) · blocked <n>
Fixed: <path:line>  <verb>  <what a user now sees>  <commit>
Left: <path:line>  <verb>  <why>
Before → after: <accessibility · visual · contract · schema result>
Tests: <n>/<n>
Not validated: <what did not run>
Risks: <…>
Revert: git revert <first>..<last> | the migration's down()
## Actionable next steps
```

Every finding has its own line. Next steps: one ready command per thing left, in a bash block. Saved as `ai/polish/final-report.md`.

## Flags and rare cases

The sheet is [`polish-full.md`](../templates/snippets/polish-full.md) (in `.claude/templates/snippets/`, else `~/.claude/templates/snippets/`). Open the one section named.

| The call | Read there |
|---|---|
| any run that fixes | *Files* |
| step 4.5; a run from `/task` | *Step 4.5* |
| `--plan` (writes a handoff file, edits nothing, exits) | *Plan* |
| `--status` `--resume` `--reset <surface>` `--refresh` `--re-audit` `--ignore-ledger` `--restart` `--surface-blockers` | *A run over several days* |

`--dry-run` shows what would change. `--exclude=<scope>` leaves surfaces out. `--allow-dirty` accepts uncommitted work.
