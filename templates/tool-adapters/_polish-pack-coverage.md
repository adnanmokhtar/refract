# `/polish` in each tool

The command is `commands/polish.md`; its rare cases are in `templates/snippets/polish-full.md`. General rules for a copy, scripts and ownership: [`_orchestration-sync.md`](_orchestration-sync.md).

**It depends on the kind of project.** Copy every branch; never merge them into one.

| Project | Skill that says how each fix is done | Evidence file in `ai/polish/` |
|---|---|---|
| frontend | skill `ui-design-sweep` | `_visual-decisions.md` |
| backend | skill `api-consistency-audit` | `_api-decisions.md` |
| data | skill `schema-consistency-audit` | `_schema-decisions.md` |
| mobile | skill `platform-conventions-audit`, then `ui-design-sweep` | `_platform-decisions.md` |

The names of the fixes are on the command's page, one list per project kind. The check refuses any other.

**Install:** `validate-polish-artifacts.sh`, `polish-parallel.sh`, `parallel-fan-out.sh`. The check has no flags: `QUIET=1`, `POLISH_DIR` and `PROJECT_KIND` come from the environment, and every failure blocks.

**Files:** the evidence file, `ai/polish/ledger.md`, `progress.md`, `final-report.md`.

A copy must keep:

- A row is done only when something changed and the change is shown. Nothing changed: `no-change`.
- A visual row needs a picture from before. No picture could be taken: `pending-review`, not done.
- A schema change ships with a migration that can be undone.
