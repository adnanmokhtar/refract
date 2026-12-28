# Learned patterns (watch list)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Code shapes that may become `ai/patterns/` entries.

## Promotion criteria (Rule of Three — same wording as the curators + watcher + /promote-pattern)

- **≥3 occurrences** of the same behavioural shape (3+ files, or the same fix recipe applied across 3+ PRs) **AND ≥2 weeks** held up. Both gates required for `READY`; 2 occurrences is duplication, not a pattern.
- Has a clear name, problem statement, and at least one worked example.
- Doesn't contradict an existing formal pattern (if it does, the existing one needs updating, not a competing pattern).

## Format per entry

```
### <pattern name>
First seen: <YYYY-MM-DD>
Occurrences: <N> (paths: file:line, file:line, ...)
Status: WATCHING | READY | PROMOTED → ai/patterns/<name>.md | REJECTED

Description: <1-2 sentences>
Worked example: <path or inline code>
Related: <links to existing patterns / rules>

Decision needed: <PROMOTE | EXPAND | DISCARD>
```

## Lifecycle

`WATCHING` → `READY` at both gates → `PROMOTED → <path>` by `/promote-pattern <name>` (learning pack; without it, copy `ai/patterns/_template.md`). One that fades is `REJECTED` with the reason and archived after a month.
