# Feedback learned (project-scoped)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

The user's corrections, kept in the repo so teammates and other tools (Cursor, OpenCode, …) see them; the global memory is on one machine only.

## Format per entry

```
### <YYYY-MM-DD> — <short rule>
Source: <session ref / commit / PR>
Repeated: <count of times this correction has been given>
Scope: <where this applies — specific module / specific layer / project-wide>
Lasts: standing | session-only

Rule: <imperative sentence — "always X" / "never Y">

Why: <user's reasoning, in their words if possible>

How to apply:
<concrete guidance — what trigger fires this rule, what the correct alternative is>

Status: WATCHING (1 occurrence) | RULE_CANDIDATE (2+ occurrences, or one explicit standing statement) | PROMOTED → <rule path> | REJECTED | SUPERSEDED → <newer entry>
```

## Lifecycle

1. `/learn-from-task` (or you, by hand; no hook does it) appends the correction as `WATCHING`.
2. Given again → `Repeated` rises and it is a `RULE_CANDIDATE`. One stated as standing the first time ("always", "never", "from now on", "make it a rule") is a `RULE_CANDIDATE` at once.
3. A candidate is promoted to `.claude/rules/<name>.md` and marked `PROMOTED`; one the user reverses is `REJECTED` with the reason.
4. **Newer wins.** A later statement that contradicts an earlier entry marks the earlier one `SUPERSEDED → <newer entry>`, both dated.

**A permission is not a rule.** "Merge it tonight", "you may push this branch", "skip the tests this
time" are `Lasts: session-only`: they authorise one session and die with it. They are never written
here, to `.claude/rules/`, or to memory as anything that a later session could read as standing
permission.
