---
purpose: The ONE canonical learning sink set — the 9 append-only raw sinks `/learn-from-task` writes and `knowledge-curator` promotes from. Every consumer links here instead of restating the table, so the producer and the promoter can never silently diverge on WHERE an observation lands or WHAT it graduates to.
imported-by: templates/packs/learning/commands/learn-from-task.md (the command; pack-scoped, there is no root commands/learn-from-task.md — verify-global-scope keeps pack commands out of the global surface) + templates/packs/learning/agents/knowledge-curator.md (the curator — one copy since Phase 6; installed by the always-on learning pack).
---

# Canonical learning sink set (shared, single source of truth)

Every observation lands in exactly one sink. `/learn-from-task` **writes** only these; `knowledge-curator` **promotes** from them at the threshold.

| Sink (raw, append-only)           | Holds                                   | Promotes to (curator) + threshold |
|-----------------------------------|-----------------------------------------|-----------------------------------|
| `ai/dynamic/learnings.md`         | raw observations + corrections-as-notes | `ai/conventions.md` (managed section) at 3 sightings + ≥2 cited examples |
| `ai/dynamic/learned-patterns.md`  | recurring code shapes                    | `ai/patterns/<name>.md` at status `READY` (≥3 files, ≥2 weeks) |
| `ai/dynamic/feedback-learned.md`  | user corrections taken                   | `.claude/rules/<rule>.md` at `Repeated >= 2` |
| `ai/dynamic/decisions-pending.md` | informal decisions awaiting validation   | `<ADR home>/<NNNN>-<slug>.md` at `VALIDATED` (≥2 weeks, ≥1 implementation); the home is the one `adr-index.py --list` detects, `ai/decisions/` only when the project has none |
| `ai/dynamic/drift-log.md`         | code-vs-convention divergence            | mark `RESOLVED` / propose convention update |
| `ai/failures/_index.md`           | approaches that did NOT work             | stays (append-only don't-retry catalog — never delete) |
| `ai/dynamic/interaction-log.md`   | per-task summary (the spine)             | archive entries >90 days |
| `ai/dynamic/changelog.md`         | one-line activity log                    | prune at >200 lines |
| `ai/dynamic/vocabulary.md`        | project terms whose meaning is not the obvious one | `ai/core/glossary.md` at 2 independent sightings + ≥1 cited `<file:line>` |

**Vocabulary** holds only a term plain English would read wrong, or two that look like synonyms and are not; the rest are in the entity table. It is promoted to the glossary's
`## Vocabulary distinctions (don't conflate)`. Two sightings, not three: a term carries a special meaning or it does not.

## Other writers

- **A fact of this project the code does not show** goes on the field's `.claude/skills/<field>-facts/SKILL.md`, by the rules of `extract-field-facts`, at once and in no sink: it needs no second sighting and no promotion.
- **What a person asks to be minded each time** goes, in the turn it is said, to the first of these that fits: a test or a check that
  refuses; `.claude/remember.json` (`remember.py`), which speaks when a task touches it; the business's rules or a facts page; a rule.
  How to talk to one person is that person's own memory. An aim or a worry guides the judgement and is written nowhere.
- **`/eval`** appends one `RAW` observation to `learnings.md` per FAIL or REGRESS, naming the guard the AI broke. It promotes nothing. Its history is `ai/evals/_scorecard.md`, which is no sink.
- **Review dismissals** go to `ai/dynamic/review-dismissals.jsonl`, no sink either and never edited by hand: refuted by the verifier (`persist-verdict.sh`), or dismissed by a person as
  `accepted-risk` / `false-positive` (`.claude/scripts/review-dismissals.py dismiss`, which `test-lock.sh` asks you to approve). `review-dismissals.py propose --write` derives
  `ai/dynamic/calibration-proposals.md`, which reaches the formal layer only through the confirm-list.

## Confirm-list and the promotion audit line

**Nothing is promoted without one human confirmation.** Candidates come from the run's diary (`ai/runs/<run>/ledger.md` § Diary), the sinks at their thresholds and
`calibration-proposals.md`. `/learn-from-task` shows one numbered line each (candidate · target · evidence); the person keeps, edits or drops, and only kept items are written.

A lesson a script can check (`memory-hygiene-scan` §7, KN-26) is proposed as a **sensor** (a hook, a lint, a test) first; a **rule** in prose is the fallback.

Each kept item appends ONE line to `ai/dynamic/promotions.md`, append-only and never pruned. The promote commands grep for it: without the line the promotion is half-done.

```
- <YYYY-MM-DD> · by <who confirmed> · <rule|sensor|precedent|pattern|adr|convention|glossary> <target path> ← <source: <sink>:<line> | ai/runs/<run>/ledger.md#Diary | calibration-proposals.md:<line>> · evidence: <file:line>[, …] · confirmed: "<the human's words>"
```

`by` is `git config user.name` when unstated.

## Reading the sinks back

`/recall <query>` (and the opt-in `recall-inject.sh` hook) search this set and the formal layer and return `path:line`. The index, `.claude/_memory-index.json`, is a cache rebuilt from these files.
