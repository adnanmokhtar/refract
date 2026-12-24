---
description: Turn a rough business idea into studied user stories and a spec — what exists today, every place it applies, conflicts with current rules, all questions at once — and, with --to-board, file the stories as cards on Trello, ClickUp, Jira, Linear or GitHub.
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /analyze-task "<idea>" [--to-board] [--resume <spec>] [--decisions <plan>]

Two passes: a business spec (4a), the person's answers, then the technical spec (4b). It writes specs, not code. For a one-liner that only needs a clear prompt use `/expand-task`. Not for a one-file change.

- **`--resume <spec>`:** the questions are answered. Skip 4a, fold the answers in, add 4b (§ 4).
- **`--decisions <plan-file | "q1=…; q2=…">`:** the answers come with the ask. Write 4a, fold them in and write 4b in one go. Only when no question is left; never to save time.

## 1. Is it new?

Search `specs/`, then the board (`/task`'s provider, read-only). A spec exists: point at it. An open card has it: name it in the spec, and with `--to-board` ask whether to add to that card or file a new one. Adding posts nothing on the card: `task-briefs.py pull`, write the spec's path in its `brief.md` as part of the ask, status `awaiting approval`, push.

**Copy the house shape.** Read two or three recent specs and use their sections, order, words and tag format; name them. None: use the shape here and print `Shape: business-pack default (no sibling specs)`; never halt for it. Invent and rename nothing. Three sections are always there: **`Brief`** (top), **`What exists today`** and **`Rules`** (before the stories). A section this task needs and no spec has gets one line saying why.

## 2. Study before a single story

[`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), then [`study-before-build.md`](../../../snippets/study-before-build.md) § 1–5 (§ 2b: what the thing is, the places it inherits, the walk):

- `ai/business-rules.md`: a rule there is a decision. A story that changes it says "today X; after this, Y" and asks.
- The code: the screens, routes and jobs the idea's nouns already have, and a precedent. A story follows its precedent unless the idea says otherwise.
- Every portal, role, list, export, print and API where the thing appears. Inherited places are in; one that neither the idea nor the definition settles is a question with the list.
- What already exists, counted: rows that break the rule, open records that would change, every action on the record.
- The project's ADRs, `ai/architecture.md`, `CLAUDE.md` for the stack.

All of it goes in `What exists today` (behaviour, precedent, places, data, conflicts) or in `Open questions`, never into an assumption.

## 3. 4a: the business spec, then stop

Give `business-analyst` the study and `ai/business-domain.md`; it writes, it does not search again. Not installed: write it yourself to the same list and note `inline:business-analyst`. It holds:

- **Brief** (`study-before-build.md` § 6), in the person's language: problem, what we will do, steps, what will not change, where, how to test.
- **Rules** ([`user-story.md`](../../../snippets/user-story.md)): numbered "if …, then …" sentences grouped by moment, changed ones *(new)*; then cases with names and numbers: the rule, now, wanted.
- User stories; `Given/When/Then` criteria, each naming its rule; `Out of scope`, never empty.
- **Requirement list** (§ 6), saved as `specs/<YYYYMMDD>-<slug>.requirements.md`. Every criterion cites its `R<n>` lines.
- **Open questions:** every gap, at once, each with options, what each changes and the nearest sentence found. Each first passes both stages of § 6: your search, then a second reader with [`question-second-reader.md`](../../../snippets/question-second-reader.md), recorded in `specs/<YYYYMMDD>-<slug>.questions.md` and held by `questions-check.py`. Those the files answered go under `Answered from the files`.

Save `specs/<YYYYMMDD>-<slug>.md`. Line one: `Spec-ID: <slug>-<4char-hash>` (of slug, time and project; it never changes). If who, what, why or the success metric cannot be answered, save first, then HALT as `INSUFFICIENT BRIEF` with the questions. Many questions alone never halt.

**Print the draft and the questions. STOP and wait.** A guess written as an answer reads exactly like an answer.

## 4. 4b: the technical spec, after the answers

In this order, and safe to repeat (4a is never rewritten, nothing answered is asked again):

1. Fold each answer into the existing `Resolved decisions`: their one home, no second section.
2. Mark each question `→ resolved: <answer>`.
3. Status `COMPLETE (gate passed — answers folded into Resolved decisions)`.
4. Append 4b to the same file.

Always: the **traceability table** (`Story | AC-ID | Test-plan item | Affected module(s)`), affected modules by path, a test plan by layer, success metrics (from `ai/project-goals.md`), and a sizing signal (`trivial | standard | heavy`). Tag each criterion `MVP` or `v2`; all `MVP` is no split.

Only when the task touches it: data (tables, keys, indexes, retention) · API (method, path) · who may do what, and personal data · speed and availability targets · failure, empty, two at once, half-written, abuse · what to log and hide · rollout (flag, order, way back, old rows) · what ships first.

By stack: frontend adds screens and state, an accessibility criterion and translation, and lists the API without designing it; fullstack adds the contract between the halves; mobile adds device features and iOS/Android parity.

## 5. Check, in order

| # | Check | If not |
|---|---|---|
| 1 | Every rule has a criterion and every criterion a rule; each AC-ID sits in one test row and at least one module; each module has a criterion | HALT |
| 2 | No `Then` says works, good, fast, properly or gracefully without a number or something seen | HALT: rewrite, or make it a question |
| 3 | Each story that takes input, changes data or calls out has a failure criterion | HALT, unless read-only |
| 4 | Who, what, why and the metric are answered | `INSUFFICIENT BRIEF` |
| 5 | One section holds the answers; no answered question reads as open | fold again |
| 6 | Real `MVP` / `v2` split; `Out of scope` not empty | write it again |
| 7 | About 7 stories at most, one area | `EPIC: consider splitting` into `<slug>-1`, `<slug>-2`, with the order |
| 8 | No conflict with an active ADR | show it; never design around it quietly |

## 6. Record, file, hand over

`ai/dynamic/changelog.md`: `spec drafted: <slug>`; `ai/status.md` if not trivial. Questions still open go to `ai/dynamic/decisions-pending.md`, and the spec stays `AWAITING CONFIRMATION`. `/learn-from-task` for questions that keep coming; three specs on one theme: propose an ADR.

**`--to-board`**, only after § 5 passes with no question open, through `/task` § *Add mode* steps 3–7. One card per story or epic part, by `user-story.md`: the idea, its own rules renumbered from 1, their cases, and its criteria as `## Acceptance Criteria`; the board's labels; `After: <card>`; `Source: specs/<file>` and the `Spec-ID`. Duplicates are skipped. Cards land in `addTo`, never a pick list, after one confirmation that shows each card's own brief in three lines.

The brief never goes on a card. After `study-before-build.md` § 0's `git check-ignore` line, write one file, `ops-local/refine/<card-key>/brief.md`, in the shape of `/task` § 1 (*One file per card*): this story only, with a link to the spec, never the whole idea's brief. Its criteria, with their `R<n>`, are `Done when`; its part of the study is `Where it reaches`; its decisions, and the OK (the role and the date), are answered `Questions`. No study or requirements file beside it. Then `task-briefs.py push <card-key>…` (exit codes: [`task-full.md`](../../../snippets/task-full.md) § *Board comments*). Without the flag, offer it at the end.

```
## /analyze-task: <slug>   [Spec-ID: <slug>-<4char-hash>]
Spec: specs/<date>-<slug>.md   ·   Open questions: <each, with its options>
Checked: <1–8>
Next: /add-feature specs/<date>-<slug>.md
Status: AWAITING CONFIRMATION (gate between 4a + 4b) | INSUFFICIENT BRIEF | EPIC (split suggested) | COMPLETE
```

One next command only: `/add-feature specs/<file>` (`--plan` to stop before edits), or after filing: a person moves the cards to a pick list, then `/task next --drain`.
