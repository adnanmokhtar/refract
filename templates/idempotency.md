---
artifact: idempotency-contract
purpose: What a second /setup-project run keeps, merges, makes again and never touches.
imported-by: commands/setup-project.md (orchestrator), Phase 4 (Apply), Phase 5 (Verify).
---

# Idempotency contract

A second run on the same repo is safe and, with nothing new, changes nothing.

| File | On a new run |
|---|---|
| `CLAUDE.md`, `ai/conventions.md`, any file with managed markers | Only the text between the markers is made again |
| Other baseline files, hooks included | Still a version we shipped: updated. Changed by the team: kept, and named in the output |
| `ai/_session-digest.md`, `ai/_convention-cheatsheet.md`, `ai/_decision-index.md` | Made again from the full files; never edited by hand |
| `ai/decisions/<NNNN>-*.md` | Never edited. A mistake is corrected by a new ADR that replaces the old one |
| `ai/runbooks/`, `ai/audits/`, `ai/runtime/`, `ai/failures/` | Added to only |
| `.claude/{rules,commands,agents,skills}/`, `ai/patterns/` | Merged with the pack three ways: a line the team wrote stays (`setup-project-full.md` § Study rows) |
| `.claude/settings.json` | Values that are there are never changed. `skillOverrides` entries are added. New hook wiring is only proposed, in `.claude/_proposed-settings-hooks.diff`, for the person to apply |
| `.claude/settings.local.json` | Never touched |

## Markers

```markdown
<!-- setup-project:managed start id=<artifact-id> v=<version> -->
<made again on each run>
<!-- setup-project:managed end -->
```

- Text outside the markers belongs to the team and stays byte for byte.
- One block belongs to one id. Never write a managed part without its markers, or edit another id's block.
- A format with no comments (JSON) is only ever added to.
- A block from an older version is migrated first when `templates/migrations/` has the step (`migrate-setup.sh`). No step: leave it, and say so.

The other two pairs, `project-specific` and `refine-enriched`, are in `apply-pack-adaptation` § Marker safety contract.

## Check

Run `apply-study-decisions.sh` and `apply-baseline-sync.sh` on the target again **without** `--apply`: they list nothing to add or sync. If they
do, the first run was not finished.
