# Round two: REFINE and ADAPTER-SYNC

The safety rules (markers, hash, rollback, one writer) are in `../SKILL.md` § Marker safety contract and hold here too.

## REFINE (Phase 4.6-DEEP; Phase 4.7-DEEP for `ai/*.md`)

The file already has a round-one block. Deepen it; do not redo the round-one decision, so no redirect and no delete here.

**Also read:** the parts of `_refine-extract.md` about this topic (a database rule: Domain entities and Hot paths; an architect agent: Architecture and Flows), the present block (what it already cites), `.claude/_setup-quality.md` for the last score, and the REFINE rows of the last decision log.

| Decision | When | Do |
|---|---|---|
| `LEAVE-DEEP-IDEMPOTENT` | score 70 or more, or the hashes logged last time still match | nothing; log the reason and the hashes |
| `ANCHOR-DEEP` | score under 70 and there is strong signal for the topic | rewrite between the markers (`anchor-block-shapes.md`) |
| `LEAVE-DEEP` | score under 70 and nothing new to cite | nothing; log `no-deep-signal-applies`. A stable state, not a failure |
| `NEW-FILE` | the deep extraction shows a file is missing (hot paths found, no query skill) | below |
| `CHANGE-anchor-with-warn` | Failure history now contradicts the body (rare) | as in round one |

**`NEW-FILE`:** take the nearest template in `~/.claude/templates/packs/<track>/<kind>/`, else a sibling's shape; fill the project block; put `gen-by: refine-deep` and `created-on: <YYYY-MM-DD>` in the frontmatter; log the signal that called for it. A recurring failure is never a new file: it is one `### ` entry in `ai/failures/_index.md`.

A source phase that came back WEAK: write what there is and put `[REFINE-WEAK: <axis>]` in the block.

**Log** in `.claude/_phase-4-6-decisions.md`. The hash is SHA-256 of the `_refine-extract.md` sections used; the next run compares it.

```markdown
## REFINE — round two (<YYYY-MM-DD HH:MM>)

| File | Decision | Score Δ | Signals consumed | Refine-extract hashes | Reason |
|---|---|---|---|---|---|
| `.claude/rules/<name>.md` | ANCHOR-DEEP | 42 → 88 (+46) | domain-entity, hot-path | entities:`<sha>`, hotpaths:`<sha>` | 7 entities, 4 hot paths cited |

### Summary (REFINE round two)
- ANCHOR-DEEP / LEAVE-DEEP / LEAVE-DEEP-IDEMPOTENT / NEW-FILE / CHANGE-anchor-with-warn: <count each>
- ROLLBACK-MARKER-DRIFT: <R> (0 in a healthy run)
- Average score: <prior> → <current> (Δ <delta>)
- Plateau check: signals_consumed = <P>%
```

## ADAPTER-SYNC (Phase 4.8-DEEP)

Brings the other tools' files up to date with what REFINE changed.

1. **Affected list:** rows in the REFINE sections of `.claude/_phase-4-6-decisions.md` and `.claude/_phase-4-7-decisions.md` with `ANCHOR-DEEP`, `NEW-FILE`, a rewrite between markers, or `MARKERS-INJECTED`. Leave out `LEAVE-DEEP*` and `ROLLBACK-MARKER-DRIFT`. Empty list: log one row `SKIPPED-NO-CHANGES (affected list empty)` and return.
2. **Adapters:** from `.claude/codebase-profile.md` § Adapters.
3. **How each is written:** `templates/tool-adapters/<adapter>/adapter.md` says which files, which format, and how a re-run behaves. Never write paths from memory. `_translate.md` and `_user-customization.md` are planned, not shipped: without them `adapter.md` decides, and the file counts as fully generated, so replacing it whole is safe.

| Decision | When | Do |
|---|---|---|
| `NO-OP-ADAPTER` | `claude-code` always; `gemini` when `GEMINI.md` only points at `AGENTS.md` | nothing |
| `RE-TRANSLATED` | the changed file has its own output in this adapter | write that one output again |
| `INDEX-REFRESHED` | `index_refresh` is true and the adapter keeps a list of commands, agents and skills | write the whole list again, every item |
| `MARKERS-INJECTED-ADAPTER` | the adapter says a person may edit the file and it has no `<!-- generated:start -->` pair | add the pair round the generated part, then re-translate; one row for both |
| `ROLLBACK-MARKER-DRIFT` | the bytes outside the markers changed | put the old bytes back; a person must look at the file |
| `NEEDS-FULL-PHASE-4.8` | the parts of the file depend on each other (`opencode.json`) | log it; Phase 5 runs the full 4.8 for that adapter only |
| `SKIPPED-NO-CHANGES` | nothing affected maps to this adapter | nothing; log it, a silent skip looks like a crash |

Every pair of affected file and adapter gives exactly one row. Phase 5 checks the full set; a missing row stops the run.

**Log** in `.claude/_phase-4-8-decisions.md`:

```markdown
# Phase 4.8 Decision Log

## REFINE adapter sync (<YYYY-MM-DD HH:MM>)

Affected: <file (decision)>, … · index_refresh = <true or false> · adapters: <list>

| Adapter | Output file | Action | Triggered by | Outside-marker hash check | Notes |
|---|---|---|---|---|---|
| cursor | `<output from adapter.md>` | RE-TRANSLATED | `.claude/rules/<name>.md` ANCHOR-DEEP | n/a, fully generated | |

### Summary
- <count of each action>
- Adapters synced: <A> / <T> selected
- Total propagation rows: <P>
```

Notes column: `FALLBACK-TO-PHASE-4.8-CONTRACT <adapter>` when there was no `_translate.md`, `WHOLLY-AUTO-GENERATED-DEFAULT` when there was no `_user-customization.md`.
