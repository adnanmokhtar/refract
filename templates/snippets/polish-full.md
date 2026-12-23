---
purpose: What /polish needs only sometimes, which is the files a fixing run writes and their checker, introducing a base the project lacks (step 4.5), the plan handoff, and a run over several days. The command's page names the one section to open.
---

# /polish: the rare cases

Read the section the page named, and no other.

## Files

All under `ai/polish/`. `~/.claude/scripts/validate-polish-artifacts.sh` checks them after the look and at the end. It takes no flags, only `QUIET=1`, `POLISH_DIR` and `PROJECT_KIND` in the environment. A verb outside the page's lists fails the file.

| Kind | File | Headings it must hold |
|---|---|---|
| web | `_visual-decisions.md` | Visual baseline evidence · a11y audit evidence · Design-token usage evidence · Per-surface findings |
| API | `_api-decisions.md` | Endpoint registry evidence · OpenAPI coverage evidence · Response-envelope evidence · Error-contract evidence · Per-endpoint findings |
| data | `_schema-decisions.md` | Schema introspection evidence · Migration history evidence · Column drift evidence · Per-table findings |
| mobile | `_platform-decisions.md` | Per-platform UI tree evidence · iOS HIG conformance evidence · Material 3 conformance evidence · Per-screen findings |

- `ledger.md`: fenced YAML, one block per finding: `id:` `status:` `closure_verb:` `gaps_in:` `gaps_closed:`; equal counts on a finished row. When the database skill says `unify-object-naming`, write `unify-index-naming` or `unify-fk-naming`.
- `final-report.md`: the page's report. `## Actionable next steps` needs a bash block, each command with its `--focus=<verb>` where it has one.
- Parallel work follows [`agent-fanout.md`](agent-fanout.md); generated code follows [`core-discipline.md`](../governance/core-discipline.md).

## Step 4.5

The five bases: `introduce:tokens`, `introduce:api-envelope`, `introduce:api-errors`, `introduce:api-naming`, `introduce:schema-naming`.

1. **Is it there already?** Look at the token file, `ai/api-conventions.md`, `ai/schema-conventions.md`, `ai/conventions.md` and `_extracted-idioms.md`.
   - The person's own file names it, or `§ Tokens` lists the token file: use it, no card.
   - A token file exists that `§ Tokens` does not list: that axis stops with "`/setup-project --refine` writes `§ Tokens` from <path>". The rest goes on.
   - Known only from a measured section: a card, with the measured shape as option 1. The person confirms once, and it is written to their file before any rename.
   - Nowhere, or marked `split`: a card.
   - One value missing from a scale that exists is not a base: `extract-token` adds it.
2. **Measure**: the axis's skill returns the shapes in use, with counts.
3. **Card**, by [`decide-before-change.md`](decide-before-change.md) § 10, kept in `ai/dynamic/decisions-pending.md`: 0. leave it; 1. the shape most of the code uses; 2. a known standard that fits (RFC 9457 errors, snake_case columns, a 4 px scale). Price each: places changed, published contracts broken, migrations on filled tables. For a schema say whether existing objects are renamed or stay. For an API always price changing the endpoints that exist; a published contract keeps its old shape until a new version.
4. **On the pick**, build it and declare it in one commit. Tokens: `_extracted-idioms.md § Tokens`, opened by `- source: <path> [declared: ai/declared-idioms.md]`, and a `tokens` row in `ai/declared-idioms.md`. A convention: `ai/api-conventions.md`, or `ai/schema-conventions.md` with `binds from: all` when existing objects are renamed, else `binds from: <today>`. An ADR when it breaks a contract or cannot be undone. Then fix against it.
5. **Left as is**: its fixes read `skipped: left as is (<key>)` and count as closed. **No pick yet**: `awaiting decision` in the progress file.

**From `/task`** (`card=`, `drain=1`, `brief=approved`): read the store and the brief in `record=` by key, build the picks found, raise no new card in the chat, hold the axes still waiting, and end with `NEEDS_INPUT` and their cards.

## Plan

`--plan` runs steps 1 to 5 of the page, edits no source, and writes `.claude/plans/polish-<slug>-<YYYYMMDD-HHmm>.md` with the headers and Plan ID of [`plan-flag.md`](plan-flag.md). Print the path, the ID and one line, then exit. `--dry-run` writes no file at all.

One step per finding, with its verb; surfaces touched are the outputs; the page's step 7 is the verification; "only the listed verbs" and "behaviour kept" are constraints. A base with no pick is a `## Known unknowns` row `Decide first: introduce:<axis>`, with all its findings; never a step.

## A run over several days

`ai/polish/progress.md` opens with the date, the kind and a summary of counts, then one block per surface:

```
### orders-list [done | in-progress | awaiting decision | blocked | pending | archived]
- Findings closed: 17 / 17 · Commits: 17 · Diff: +84 / -126
- Before → after: a11y 88 → 96 | OpenAPI 0 breaking | 4 columns renamed
```

A plain `/polish` takes the surfaces whose pick has arrived, then the next pending one. A named scope skips ahead.

| Flag | Does |
|---|---|
| `--status` | prints progress, changes nothing |
| `--resume` | goes on with the surface in progress |
| `--reset <surface>` | does one again |
| `--refresh` | adds new surfaces as pending, marks removed ones archived, keeps the rest |
| `--re-audit` | ignores stored verdicts and looks at every surface again; what is back is fixed in the same run |
| `--ignore-ledger` | the same from nothing: backs up `ai/polish/*` to `*-<iso>.bak.md`; ADRs still count |
| `--restart` | backs up the progress file and starts over; commits stay |
| `--surface-blockers` | prints every halted finding |
