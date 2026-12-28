---
purpose: How a user story is studied and written — every door read in the code, the rules first as numbered points, then cases with names and numbers, then criteria that each name their rule — so a reader who does not know the code can confirm it before anything is built.
---

# User story — studied door by door, rules first

Its readers do not know the code: the product owner, support, the tester. They can confirm a rule; they
cannot confirm a paragraph. So rules come first, and a wrong one costs a word instead of a rebuild.

Used by `/task` (§ *Add mode*, a card that holds a story; § *Refine mode*, the story of a card that
exists), `/analyze-task` Phase 4a through `business-analyst`, and `/expand-task` when its prompt changes
what a user may do.

**The project's own shape wins.** `.claude/templates/card/story.md`, when it exists, is read with this
page: it adds the project's kinds of customer and record, its language and skeleton, and where the story
is sent. It never drops a step below.

## The steps

1. **Study it in the code, door by door** ([`study-before-build.md`](study-before-build.md) § 1–5).
   A door is one way the thing can happen: each form, import, API, webhook, portal, job, and each
   later action on the record (edit, copy, return, cancel). The list comes from a search, never from
   the card's own. For each: what happens now, on the server and on the screen, and the message shown,
   with its `file:line` in `study.md`. Live data only counts what already exists (§ 4 there).
2. **Write the rules.** One plain sentence each, "if …, then …", numbered straight through, grouped by the
   moment they apply, never in a table. Every kind of customer and record is covered, alone and mixed;
   a combination the system refuses is a rule too. One this story adds or changes is marked *(new)*;
   an unmarked one works today and stays.
3. **Write the cases**, each with names and numbers: the rule by its number, what happens now written
   out (never "as today"), and what is wanted, on the same example. Every sum is added up first.
4. **Write the acceptance criteria**, each naming the rule it checks, each something a person can try.
   A rule no criterion checks is a gap; a criterion no rule covers is a missing rule.
5. **Say what does not change**, and who has to be told before release.
6. **Ask what is left**, once, through both stages of `study-before-build.md` § 6. What the card, a
   recorded rule or a precedent settles is written as our decision, with its source, and is not asked.
   A question goes in the story itself, with today's behaviour, an example, and the options.
7. **A reader who did not write it** checks every "now" against the code, every line of the original
   request against the rules, and every rule against the cases and criteria, and looks for a door the
   story missed. What it proves wrong is corrected before anyone else reads the story.
8. **Put it where the team reads it** (the card's description, or `specs/`), after checking nobody
   edited it since it was read. What the author wrote is kept; a line dropped or changed is told to
   the person. Read it back and compare.
9. **An answer goes back into the rules the same day:** the rule, its cases and its criteria change
   together, and the question leaves the list. An answer that contradicts an older one is shown
   beside it and asked, never merged in silence.

**A story is not a go.** Nothing is built until the person says so.

## The skeleton

In the language of its readers, with no code terms, `file:line` or table names: those stay in `study.md`.

```markdown
## The idea
<two lines: what happens, and who it affects>
**As** <who>, **I want** <what>, **so that** <why>.

## Words used here
- **<word>:** <its meaning, in the user's words>

## Rules
**<the moment: e.g. when the order is accepted>**
1. If <condition>, <what happens>.
2. If <condition>, <what happens>. *(new)*

A rule with no mark works this way today and does not change.

## Cases
### Case 1: <who, and where the record came from>
- **Example:** <names and numbers>
- **Rule:** <its number and its sentence>
- **Now:** <what happens, written out>
- **Wanted:** <the result, on the same example>

## Acceptance Criteria
1. <something a person can try> (rule 1)

## Not changing
- <what a reader might think changes>

## Before release
- <who has to know first>

## Questions
**Question 1: <the question>**
- **Now:** <what happens, written out>
- **Example:** <names and numbers>
- a) <option, and its result> **(our proposal, because <reason>)**
- b) <option, and its result>
```

An empty section is left out, except **Rules** and **Acceptance Criteria**.

## Beside the requirement list

The build is checked against `requirements.md` (`study-before-build.md` § 6). Each `R<n>` line is one rule
at one door and cites the rule's number, so a rule or a door with no line is a gap.

## Working files

`story.md` beside the card's `brief.md` and `study.md`, and `story-v<n>.md`, the text before each
edit: how step 8 knows whether somebody changed it, and how a dropped line is found.
