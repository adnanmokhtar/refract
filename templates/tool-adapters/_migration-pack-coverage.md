# The migration pack in each tool

How a tool names a command or skill is on its own page; one without agents or skills: [`_orchestration-sync.md`](_orchestration-sync.md).

## Copy all of it

| Part | What |
|---|---|
| Rule | `rules/migration-discipline.md`. Not `references/`: those are examples for pack authors |
| Patterns | the four in `templates/packs/migration/ai-patterns/`, where most of the rules live: tiers, halts, closure verbs, statuses |
| Commands | all 21 in `templates/packs/migration/commands/`. The ones people type: `/migrate`, `/port-feature`, `/migration-recheck`, `/migration-sync` |
| Skills | all 10 in `templates/packs/migration/skills/` |
| Agents | `migration-architect`, `parity-auditor` |
| Scripts to install, together | `validate-migration-artifacts.sh`, `migration-doctor.sh`, `migration-reachability.sh`, `migration-detect-existing.sh`, `migrate-parallel.sh`, `parallel-fan-out.sh` |

From an edit hook, call the check with `--hook-mode` on edits under `ai/migration/`.

### Rule-bundle requirement

The rule points at the four patterns: copy them with it, and never paste one into the other.

## Files every tool reads and writes the same way

| File | Holds |
|---|---|
| `ai/migration/_v2-anchors.md` | the kind of project, where the old and new code live, the model files. Shape: `templates/packs/migration/_v2-anchors-schema.md`. The checks read it |
| `ai/migration/ledger.md` | one row per feature |
| `ai/migration/contracts/`, `plans/`, `audits/` | one file per feature |
| `ai/migration/cutover-evidence/<feature>-<stage>.json`, `ai/migration/reachability/<feature>.md` | proof that the new code is reached and switched on |
| `ai/migration/sync-state.md` | the last old commit taken over |
| `ai/migrate/progress.md` | where `/migrate` stands. The only file in `ai/migrate/` |

An audit file opens with `auditor_agent_id`, `auditor_mode`, `audit_date`, `v1_commit_pinned` and `v2_commit`. A tool with no agents writes `rule-only-mode/<tool>/<UTC>` as the agent id, so nobody takes it for an independent audit; a row marked `revenue_critical` or `tenant_isolation` then needs a second pass by a person.

## What must not get lost

- The old code decides what the feature does, the new code how it is built.
- `/migrate` stays simple for the person: no phase names or stops in its answer. A real blocker is one line under "Blockers".
- **`/migration-recheck` reads both sources again, line by line**, needs no plan or ledger, and uses no saved audit. It works out what the person means by "the orders module"; it does not search for the word.
- **`/migration-sync` refuses to pull** when the old code has uncommitted changes, is on the wrong branch or on none, cannot be fetched, or is ahead of its remote. It does not warn and go on.
- Its last-commit mark moves only when everything before it is settled. With no saved mark and no `--since`, it prints a proposal and stops.
- Every changed piece ends as taken over, left out on purpose, or still open. The raw change is read again before it is counted.
- **A review is approved by a person.** A tool with pull-request reviews may copy that approval into the record; no tool writes one itself.
- A row about security is never moved to a lighter tier.
- Waiting for another repo: the row carries the task's id from the shared list, `/cross-repo-task`. A tool with no commands edits that list by hand.
- A tool with little support still gets the pack, and the page says what is missing.
