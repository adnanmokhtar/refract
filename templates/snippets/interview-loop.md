---
purpose: Canonical live-interview loop — close the unknowns by asking the user, instead of recording them as open questions. Used by commands that would otherwise emit an unknown for someone else to resolve later.
---

# Interview loop (close the branch, don't log it)

An open question in an artifact is handed to whoever reads it next. Ask the user while they are still here, and stop when no remaining branch would change the output.

## 1. Read before asking

Run the command's Phase 3 reads first. **Halt:** a question the sources answer at a citable `<path:line>` is never asked. What is left is sorted by [`ask-policy.md`](ask-policy.md) § 2: under
`technical: decide` a technical branch is closed with its source and listed for approval; the business branches are the interview.

## 2. Every question must be load-bearing

Write the consequence before the question. **Halt:** a consequence that is empty, "context" or the whole artifact deletes the question.

```
branch:      refund destination
consequence: ## Scope — IN + ## Data model touchpoints + acceptance criterion 2
question:    Does a refund return to the original card, or to wallet credit?
```

## 3. Ask in rounds, not in a stream

At most 4 a round, related ones together, the branch that decides the shape of the work first; derive the rest again after each round. With `AskUserQuestion`, each option says its real consequence.

## 4. Never answer on the user's behalf

**Halt:** the "obvious" choice filled in, silence taken as assent, a partial answer read as whole. An assumption stated for confirmation is open until the user answers.

## 5. Keep a branch ledger

| id | branch | consequence | state | answer / deferral reason |
|----|--------|-------------|-------|--------------------------|
| B1 | refund destination | Scope-IN, Data model, AC2 | CLOSED | original card |
| B2 | who may refund | Auth & permissions | DEFERRED | needs the finance owner, not this user |

`OPEN`, `CLOSED`, or `DEFERRED` with the person, document or measurement that closes it.

## 6. Stopping condition (checkable, not felt)

**Zero branches `OPEN`.** Then `CLOSED` ones are written as decided content, with no hedge, and only `DEFERRED` ones become `## Open questions`, each with who closes it. This overrides any minimum
count of open questions a command asks for.

## 7. Report what the interview cost and bought

```
Interview: <n> rounds, <n> questions asked, <n> branches closed, <n> deferred
Not asked (already in source): <n>
Deferred: <branch> — <who closes it>
```
