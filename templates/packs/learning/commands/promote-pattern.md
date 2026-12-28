---
description: "Turns a READY entry of ai/dynamic/learned-patterns.md into a written pattern, ai/patterns/<name>.md, after you approve the draft. Not for spotting new shapes (@pattern-emergence-watcher) or decisions (/promote-decision)."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /promote-pattern <name>

No name: list the ready entries and ask.

**Refuse, and say why:**
- no such entry in `ai/dynamic/learned-patterns.md` (run `@pattern-emergence-watcher` first);
- not `READY`, and not `WATCHING` with 3 files and 2 weeks; print the count and the age;
- it is the framework's own default shape, or too general to follow ("auth pattern");
- `ai/patterns/` already covers it, or says the opposite: the user extends or supersedes that one;
- `ai/failures/_index.md` says it was tried and failed.

## Steps

1. Open **every** occurrence: is the shape really the same?
2. `@knowledge-curator`, mode `promote`, drafts `ai/patterns/<name>.md` in the style of its neighbours: `# Pattern: <Name>` (what it is, when, the problem it solves), then `## Context`, `## Structure`, `## Example` (real code from the cleanest occurrence), `## Variants` (only if there are some), `## Trade-offs` (and when not to use it), `## Common mistakes`, `## Testing`, `## References` (occurrences, ADRs, rules).
3. **Show the draft and ask. This is the only approval.**
4. On yes: write the file; mark the entry `PROMOTED → ai/patterns/<name>.md`; add `Pattern promoted: <name>` to `ai/dynamic/changelog.md`; add to `ai/dynamic/promotions.md` the line `pattern ai/patterns/<name>.md ← ai/dynamic/learned-patterns.md:<line>`, the occurrences as evidence, the user's words as `confirmed:` ([`learning-sink.md`](../../../snippets/learning-sink.md)); then `@knowledge-curator` mode `regenerate`.

## Check before you say done

Stop and name what fails; half promoted is worse than not promoted. No placeholder in the file; the entry's name once in `learned-patterns.md`, on the `PROMOTED` line; one line in the changelog, one in `promotions.md`; `ai/_session-digest.md` no longer lists it as emerging (if it does, regenerate, do not edit).

## Report

The file, the entry's new state, the count of occurrences. Offer, do not do: a rule that should point to the pattern; an ADR when alternatives were weighed (`ai/dynamic/decisions-pending.md`); an `/eval --seed` case. The user edited the draft: record the correction in `feedback-learned.md`.
