---
artifact: decision-engine
purpose: Which input wins when the prompt, the code, the old setup and the packs disagree, and how sure a claim is.
imported-by: commands/setup-project.md (orchestrator) and every phase that chooses by mode or track.
---

# Decision engine

## What to know before deciding

| Input | From |
|---|---|
| Stack | manifests, lockfiles, folders |
| Business domain | entity and folder names, dependencies, prompt |
| Why it exists, for whom, how mature | README, prompt, one question (Phase 2.y) |
| Existing setup | `.claude/`, `ai/` |
| What was tried and failed | `ai/failures/_index.md` |
| Prior knowledge (REFRESH) | `.claude/_refresh-extract.md` |

One of them truly unknown: ask ONE question that covers everything missing. Do not guess.

## Rules

1. Domain decides what content is made; stack decides how it is written.
2. The project's intent beats the domain's defaults: an internal shop tool needs no billing content.
3. A file the project wrote is never replaced by a pack file. A specialised project agent (`nestjs-architect`) means the generic one is not added.
4. In a COPY track, pack text is copied whole; a shorter output than its source is a fault. In an AUTHOR track (Phase 4.2), the pack gives the
   topics and the code gives the content.
5. In a workspace the root gets only orchestration; each sub-project gets its own full setup.

## Who wins

| Conflict | Winner |
|---|---|
| Prompt against manifest on the stack | Ask |
| Weak domain signals against the prompt | The prompt; say the signals were weak |
| Two domains with 3 or more signals each | Both apply |
| An ADR against the code | The code, for how it is today; offer an ADR about the drift |
| A pack rule, pattern or file naming against the project's | The project's, stated in the block on top; the pack's text stays below as background |
| A pack rule against a failure already recorded | The failure, until new evidence replaces it. The plan names it, and using the approach anyway needs the person's word |
| REFRESH, structure (stack, bases, paths, conventions) | The code. Log the old claim as a stale extract item |
| REFRESH, answers people gave (terms, intent, corrections, custom rules) | The extract |

## How sure

Tag each classification in the plan: `[CONFIDENT]` 3 or more signals agree; `[INFERRED]` 1 or 2; `[UNKNOWN — assumed default]` and
`[CONFLICT]` are asked in the plan.
