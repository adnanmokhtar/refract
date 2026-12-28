# Vocabulary (raw term sink)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Append-only sink for **terms this project uses in a sense the plain English reading would get wrong**, and for pairs that look like synonyms and are not: `session-context → ai/dynamic/vocabulary.md → ai/core/glossary.md § Vocabulary distinctions (don't conflate)`.

## What belongs here — and what does not

**Log**:
- a term narrower, wider or other than its ordinary reading (`materialize` here means "given a filesystem slot", not "computed");
- two terms that look interchangeable and are not (`cancel` vs `void`, `member` vs `user`);
- a word the team says constantly that no document holds.

**Do NOT log**:
- an entity's name: it belongs in `ai/core/glossary.md § Core entities`;
- framework or language vocabulary that means what it means everywhere;
- a name you propose: this records language the project **already speaks**.

## Format per entry

```
### <YYYY-MM-DD> — <term>
Source: <session ref / commit / PR / user's own wording>
Seen: <count of INDEPENDENT sightings — different files or different sessions>

Means here: <the project-specific meaning, one sentence>
Does NOT mean: <the ordinary reading it gets confused with — or the sibling term it is not>
Cited at: <path:line>   ← required; an uncited term is not promotable

Status: RAW (1 sighting) | PROMOTE_CANDIDATE (2+) | PROMOTED → ai/core/glossary.md | DISCARDED
```

## Promotion threshold

- **2** independent sightings + ≥1 resolving `<file:line>` → `PROMOTE_CANDIDATE` → written into `ai/core/glossary.md`, the entry marked `PROMOTED`. (A code shape needs 3, to rule out coincidence; a term does not.)
- A term whose citation no longer resolves is `DISCARDED` with that reason, never promoted.

## Log

_Empty until the first entry._
