---
name: evidence-trace
description: "Use when asked where a requirement or a backlog item comes from, who asked for it, or what can be cut: traces every requirement to its research, tickets, metric, contract or law, and names those with no source and those whose source does not say it."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: evidence-trace

In a tracker, a proven need, a bet and a forgotten meeting all look the same. A bet is a fair reason to build; an unlabelled one is not.

**Stop and say so when** no source can be reached at all (say the trace could not be done, not that everything is baseless); research exists only as raw notes (`/synthesize-research` first); or the set is a sample (list every requirement or do not run). A source you may not open: `UNVERIFIED — access required`.

## Method

1. **List every requirement** with its place, including those only said aloud.
2. **Find the source** and class it. "Research says" is not a link; a finding number, a query or a clause is.

| Class | Supports |
|---|---|
| observed behaviour (metric, session) | that it happens, how often |
| support or sales record | how often, how bad, who |
| research finding ("5 of 8") | why |
| commitment, law, security finding | an obligation, whatever the evidence |
| survey, vote | interest only |
| internal opinion | an idea to test |

3. **Open the source. Do not trust the citation.** Does it say what the requirement claims? Is it strong enough (a survey does not prove people will pay)? Is it older than a big product change? Is it about the same people? One loud account proves how bad, not how common. A source that does not support it is **MISLINKED**: worse than none, because nobody looks again.
4. **Split those with no source**, by name: `candidate assumption` (to `assumption-ledger`), `candidate cut` (nobody can say why it is there), `infrastructural` (needs a technical, security or legal reason, named).

## Output

```
## evidence-trace — <requirement set> — <date>
Requirements enumerated: <n>
| # | Requirement | Evidence class | Source (locator) | Link verified | Currency | Verdict |
|---|-------------|----------------|------------------|---------------|----------|---------|
Totals: evidence-backed <n> · binding <n> · labelled assumption <n> · UNSOURCED <n> · MISLINKED <n> · UNVERIFIED (access) <n>
Unsourced, by name: | # | Requirement | Split | Proposed action |
Mislinked, by name: | # | Requirement | Claimed source | What the source actually supports |
Superseded (their finding was changed by a later synthesis): <names>
```

Names, never only counts. The table feeds `/audit-requirements --spec`, `@requirements-reviewer` and `@scope-arbiter`. Whether a requirement can be checked is `acceptance-criteria-check`.
