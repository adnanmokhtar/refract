---
description: "Hires expert testers for a round: several people at once use the running product with no script, hunt what nobody thought of, and hand back one ranked list. For finished cards, an area or the whole product. Not a test suite (/run-tests), one change's walk (@app-tester) or one flow on paper (/walk-scenarios)."
kind: command
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /tester [<cards | area | all>] [--as=<people>] [--minutes=40] [--fix]

"Test it as a tester would" is this. It blocks no card and changes no code. No scope: what was finished since the last round.

## 1. Where to look

Read, in this order: the scope's own cards or tickets and their "Done when"; the business rules of each area; **what broke before**
(cards that came back, the last months' fixes by area, support's complaints); `ai/test-rounds.md`, the rounds so far.

A round over the product goes through its parts one after another and never tests one twice before all are done:
`python3 .claude/scripts/review-cycle.py ai/test-rounds.md next 3` gives the parts whose turn it is (the first time, `start` it with
the areas of `ai/modules.md` that a person can see, dearest first). Named cards or a named area go first, whatever the turn.

## 2. Three to five charters

One line each: **as** <a real kind of person>, **explore** <area>, **with** <records, a second person, a phone, a sheet>, **to find**
<the harm>. A charter names no steps. Between them they hold: every kind of person the scope touches; money followed from the
first screen to the last report, when there is money; two people on one record; the seam between two cards that landed together;
and one place this product broke before. Say them to the person in one short list and go on; do not wait.

## 3. Send them together

1. The app first: `app` of `.claude/testing.json`, in the background, on a copy of the data; never a shared or live system. No window opens.
2. One `exploratory-tester` a charter, all in one message, five at most. Each gets its charter, the address, who to be, **a workspace
   or records of its own** so none treads on another, its own folder for pictures, the business rules' sections, and what broke there before.
   Never the code, the diff, or what you suspect.
3. A clock ends each at its minutes. `--minutes` over 40: set `minutes` in `.claude/testing.json` for the round, and put it back.

## 4. What comes back is a report, not a verdict

For each finding, yourself: run its acts again from a new record. Then ask whether somebody wanted it so: search it
(`what-is-written.py`, the words of the screen in each language, `--at` its line of code), and write its row of `findings.md`
([`refute-before-report.md`](../templates/snippets/refute-before-report.md) § 0) for a second reader, who did not find it, and a third beside it where a mend would change money, a right, the stock or saved records.
`findings-check.py` passes before anything is told. It ends as one of:

- **fault:** happened again, and a rule, another place or a sibling says otherwise. Find its cause and every other place with the same
  cause, and whether it was there before the scope's cards (`git log`, the released version);
- **as designed:** a rule, a card, a person's file or a test's name says so. Name it; if a tester could not know it from the screen, that is a line about the screen;
- **question:** no rule decides it: today, an example with numbers, your recommendation;
- **gone:** it did not happen again. Say so with what was seen once; money, stock or access is tried three times first.

Two testers, one cause: one line. Compare with the open cards before calling it new.

## 5. Tell it, and remember it

One list, worst first: money and stock, then lost data, then who sees what, then work that stops, then looks. Each line: who meets
it, what happens, how often, old or new. Then what was tried and held, and what nobody reached: a short list with a gap told is worth
more than a long one.

`ai/test-rounds.md`: `review-cycle.py … mark "<part>" holds|open "<n faults, date>"` for each part, and one line for the round. A
part with a fault stays open until its fix is tried by the same acts.

It fixes nothing unless asked (`--fix`, or in their words): then each fault through `/fix-bug`, its acts as the failing test at the
lowest level that shows it, and the same acts again after. A fault the round found and no test could have is a gap in the suite: name it.

## Output

```
/tester — <scope>   Status: COMPLETE | INCOMPLETE — <why>
Round:     <n> testers · <minutes> · <acts> acts · as <people>
Faults:    <n>, worst first: <who meets it> — <what happens> · again: <acts> · <new or old> · <picture>
Questions: <n>
Held:      <what was tried hardest and did not break>
Not reached: <parts and people>
Next round starts at: <part>
```
