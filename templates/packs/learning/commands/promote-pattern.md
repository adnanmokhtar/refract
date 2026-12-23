---
description: "Graduate a READY entry in learned-patterns.md into a formal ai/patterns/<name>.md (curator draft, one approval)."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /promote-pattern <name>

Turns a watched code shape into a written pattern. No name: list the ready entries and ask.

**Refuse, and say why:**
- no such entry in `ai/dynamic/learned-patterns.md` (run `@pattern-emergence-watcher` first);
- not `READY`, and not `WATCHING` with 3 files and 2 weeks; print the count and the age;
- it is the framework's own default shape, or too general to follow ("auth pattern");
- `ai/patterns/` already covers it, or says the opposite: the user extends or supersedes that one;
- `ai/failures/_index.md` says it was tried and failed.

## Steps

1. Read the entry, open **every** occurrence and check that the shape is really the same, and read one or two files in `ai/patterns/` for style.
2. Dispatch `@knowledge-curator`, mode `promote`, to draft `ai/patterns/<name>.md`:
   ```markdown
   # Pattern: <Name>
   <what it is, when to use it, the problem it solves>
   ## Context
   ## Structure
   ## Example        (real code from the cleanest occurrence)
   ## Variants       (only if there are some)
   ## Trade-offs     (and when not to use it)
   ## Common mistakes
   ## Testing
   ## References     (occurrence files, ADRs, rules)
   ```
3. **Show the draft and ask. This is the only approval.**
4. On yes: write the file; mark the entry `PROMOTED → ai/patterns/<name>.md`; add `Pattern promoted: <name>` to `ai/dynamic/changelog.md`; add to `ai/dynamic/promotions.md` the line `pattern ai/patterns/<name>.md ← ai/dynamic/learned-patterns.md:<line>`, the occurrences as evidence, the user's words as `confirmed:` ([`learning-sink.md`](../../../snippets/learning-sink.md)); then `@knowledge-curator` mode `regenerate`.

## Check before you say done

Stop and name what fails; half promoted is worse than not promoted.
- The file has every section and no placeholder.
- The entry's name is found once in `learned-patterns.md`, on the `PROMOTED` line.
- One line in the changelog, one in `promotions.md`.
- `ai/_session-digest.md` no longer lists it as emerging; if it does, regenerate, do not edit.

## Report

The file, the entry's new state, the count of occurrences. Offer, do not do: a rule that should point to the pattern; an ADR when alternatives were weighed (`ai/dynamic/decisions-pending.md`); an `/eval --seed` case; `/learn-from-task`. The user edited the draft: record the correction in `feedback-learned.md`.
