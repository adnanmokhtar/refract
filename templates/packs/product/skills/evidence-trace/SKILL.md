---
name: evidence-trace
description: "Traces every requirement or backlog item to its research, ticket, metric, contract or law, and names those with no source or one that does not say it. For 'who asked for this', 'what can be cut'. Not for wording (acceptance-criteria-check)."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: evidence-trace

In a tracker, a proven need, a bet and a forgotten meeting all look the same. A bet is a fair reason to build; an unlabelled one is not.

**Stop and say so when** no source can be reached at all (say the trace could not be done, not that everything is baseless); research exists only as raw notes (`/synthesize-research` first); or the set is a sample (list every requirement or do not run). A source you may not open: `UNVERIFIED — access required`.

1. **Every requirement** with its place, including those only said aloud.
2. **Its source, classed** as in `ai/patterns/problem-framing.md` § Evidence, strongest first; a commitment, law or security finding is an obligation, whatever the evidence. "Research says" is not a link; a finding number, a query or a clause is.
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

Names, never only counts. `/audit-requirements --spec`, `@requirements-reviewer` and `@scope-arbiter` read the table.
