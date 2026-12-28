---
name: assumption-ledger
description: "Lists what a plan or brief takes for granted, ranked by impact and uncertainty, each with its cheapest test, expiry date, owner and decision. For 'what should we find out before building'. Not for a requirement's source (evidence-trace)."
kind: skill
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: assumption-ledger

A wrong belief is not the danger; one nobody noticed is. The result is a short ranked list whose top rows are the cheapest things to find out this week.

**Stop and say so when** there is no plan to read; or there is no stated goal, so impact has nothing to be measured against (then give the list unranked).

- **Find them** in the confident sentences: "users will finally be able to…" (desirability), "customers keep asking for…" (prevalence), "this unlocks the enterprise segment" (willingness to pay or switch), "straightforward once the schema is there" (feasibility), "at scale the cost is negligible" (viability), "the vendor's API supports this" (dependency), "before the competitor ships" (timing), "we have done something similar" (capability), "it will be in the main menu" (adoption path).
- **Write each so it can be false**: "at least 30% of mid-plan accounts do this monthly", not "users value convenience".
- **Score.** Impact if false: `fatal` (the plan fails), `major`, `minor`. Uncertainty: `high` (nobody checked), `medium` (indirect or old evidence), `low`. `fatal` with `high` blocks commitment, and there are usually two or three.
- **Cheapest test**, not the most rigorous: query existing data, read tickets, ask five customers, do it by hand for one. Name its cost and **which result would change the decision**. No result would: skip the test and say so.
- **Expiry and decision.** An ISO date after today, a named owner, and a decision: `open`, `tested: <result> (<date>)` or `accepted: <named person>`, nothing else. `Feature` holds the success file's slug (empty or `*` for all). `launch-readiness` §6 reads these columns by their names.

A thing one can check in an afternoon is a task, not an assumption: move it. About ten rows at most.

## Output

Append to `ai/product/assumptions.md` and close the brief with it. Never drop an earlier row; carry open ones forward.

```
## assumption-ledger — <plan / brief> — <date>
Objective the impact is measured against: <metric or goal>
| # | Assumption (falsifiable) | Category | Impact | Uncertainty | Rank | Cheapest test | Cost | Would change | Expiry | Owner | Decision | Feature |
|---|--------------------------|----------|--------|-------------|------|---------------|------|--------------|--------|-------|----------|---------|
Top rows (fatal × high): <n> · Tests runnable this week: <n> · Past expiry from earlier ledgers: <names>
Recommendation: <test before committing | commit and monitor | do not commit>
```

## Verify (postconditions)

Contract: [`postcondition-check.md`](../../../../snippets/postcondition-check.md). Report each, or `NOT RUN (<reason>)`:

- P1 every earlier row is still there (`git diff`, or the file read before writing).
- P2 every new row has a number or a countable outcome.
- P3 every new row has valid Impact, Uncertainty, Expiry, Owner and Decision.
- P4 about ten rows or fewer, `fatal × high` first.
- P5 `Would change` is filled and is not the test repeated.
- P6 rows past their expiry and still open are named.
- P7 no afternoon task is listed as an assumption.

P3 and P6 by machine, with `launch-readiness` installed: `python3 -I .claude/skills/launch-readiness/scripts/readiness-score.py --repo=. --scope=repo --rule=PRR-LR-6` exits 2 while one is past expiry and undecided.
