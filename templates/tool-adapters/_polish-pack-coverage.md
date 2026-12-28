# `/polish` in each tool

General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md). Copy `commands/polish.md` and `templates/snippets/polish-full.md`, every project-kind branch, never merged into one:

| Project | Skill that says how each fix is done | Evidence file in `ai/polish/` |
|---|---|---|
| frontend | skill `ui-design-sweep` | `_visual-decisions.md` |
| backend | skill `api-consistency-audit` | `_api-decisions.md` |
| data | skill `schema-consistency-audit` | `_schema-decisions.md` |
| mobile | skill `platform-conventions-audit`, then `ui-design-sweep` | `_platform-decisions.md` |

The check refuses a fix name that is not on the command's list for that kind.

**Install:** `validate-polish-artifacts.sh`, `polish-parallel.sh`, `parallel-fan-out.sh`. The check has no flags: `QUIET=1`, `POLISH_DIR` and `PROJECT_KIND` come from the environment, and every failure blocks.
**Files:** the evidence file, `ai/polish/ledger.md`, `progress.md`, `final-report.md`.

A copy must keep:

- A row is done only when a change is shown. Nothing changed: `no-change`.
- A visual row needs a picture from before. None could be taken: `pending-review`, not done.
- A schema change ships with a migration that can be undone.
