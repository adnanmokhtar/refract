---
description: "Turns a rough business idea into studied user stories and a spec: what exists today, every place it applies, conflicts with current rules, all questions at once. --to-board files them as cards. A one-liner: /expand-task."
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /analyze-task "<idea>" [--to-board] [--resume <spec>] [--decisions <plan>]

Two passes: a business spec (4a), the person's answers, then the technical spec (4b). It writes specs, not code. Not for a one-file change.

- **`--resume <spec>`:** the questions are answered. Skip 4a and do § 4.
- **`--decisions <plan-file | "q1=…; q2=…">`:** the answers come with the ask. Write 4a, fold them in and write 4b in one go. Only when no question is left; never to save time.

## 1. Is it new?

Search `specs/`, then the board (`/task`'s provider, read-only). A spec exists: point at it. An open card has it: name it in the spec, and with `--to-board` ask whether to add to that card or file a new one. Adding posts nothing on the card: `task-briefs.py pull`, write the spec's path in its `brief.md` as part of the ask, status `awaiting approval`, push.

**Copy the house shape** of two or three recent specs: sections, order, words, tags; name them. None: use the shape here and print `Shape: business-pack default (no sibling specs)`; never halt for it. Three sections are always there: **`Brief`** (top), **`What exists today`** and **`Rules`** (before the stories).

## 2. Study before a single story

[`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), then [`study-before-build.md`](../../../snippets/study-before-build.md) § 1–5, with the ADRs and `ai/architecture.md`. All of it lands in `What exists today` (behaviour, precedent, places, data, conflicts) or in `Open questions`, never in an assumption. A story that changes a rule of `ai/business-rules.md` says "today X; after this, Y" and asks.

## 3. 4a: the business spec, then stop

Give `business-analyst` the study and `ai/business-domain.md`; it writes, it does not search again. Not installed: write it yourself and note `inline:business-analyst`. It holds:

- **Brief** (`study-before-build.md` § 6), in the person's language.
- **Rules**, then cases with names and numbers, stories, and `Given/When/Then` criteria that each name their rule ([`user-story.md`](../../../snippets/user-story.md)); `Out of scope`, never empty.
- **Requirement list** (§ 6), saved as `specs/<YYYYMMDD>-<slug>.requirements.md`. Every criterion cites its `R<n>` lines.
- **Open questions:** every gap, at once, each with options, what each changes and the nearest sentence found. Each first passes both stages of § 6 (your search, then [`question-second-reader.md`](../../../snippets/question-second-reader.md)), recorded in `specs/<YYYYMMDD>-<slug>.questions.md` and held by `questions-check.py`. Those the files answered go under `Answered from the files`.

Save `specs/<YYYYMMDD>-<slug>.md`. Line one: `Spec-ID: <slug>-<4char-hash>` (of slug, time and project; it never changes). If who, what, why or the success metric cannot be answered, save first, then HALT as `INSUFFICIENT BRIEF` with the questions. Many questions alone never halt.

**Print the draft and the questions. STOP and wait.** A guess written as an answer reads exactly like an answer.

## 4. 4b: the technical spec, after the answers

Safe to repeat: 4a is never rewritten, nothing answered is asked again. Fold each answer into `Resolved decisions`, their one home; mark each question `→ resolved: <answer>`; set the status `COMPLETE (gate passed — answers folded into Resolved decisions)`; append 4b to the same file:

- Always: the **traceability table** (`Story | AC-ID | Test-plan item | Affected module(s)`), affected modules by path, a test plan by layer, success metrics (from `ai/project-goals.md`), a sizing signal (`trivial | standard | heavy`), and each criterion tagged `MVP` or `v2`; all `MVP` is no split.
- Only when touched: data (tables, keys, indexes, retention) · API · who may do what, and personal data · speed and availability targets · failure, empty, two at once, half-written, abuse · what to log and hide · rollout (flag, order, way back, old rows).
- Frontend adds screens, state, accessibility and translation, and lists the API without designing it; fullstack adds the contract between the halves; mobile adds device features and iOS/Android parity.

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

`ai/dynamic/changelog.md`: `spec drafted: <slug>`; `ai/status.md` if not trivial. Questions still open go to `ai/dynamic/decisions-pending.md`, and the spec stays `AWAITING CONFIRMATION`. Then `/learn-from-task`.

**`--to-board`**, only after § 5 passes with no question open, through `/task` § *Add mode* steps 3–7. One card per story or epic part, by `user-story.md`: the idea, its own rules renumbered from 1, their cases, and its criteria as `## Acceptance Criteria`; the board's labels; `After: <card>`; `Source: specs/<file>` and the `Spec-ID`. Duplicates are skipped. Cards land in `addTo`, never a pick list, after one confirmation that shows each card's own brief in three lines.

The brief never goes on a card. After `study-before-build.md` § 0's `git check-ignore` line, write one file, `ops-local/refine/<card-key>/brief.md`, in the shape of `/task` § 1 (*One file per card*): this story only, with a link to the spec. Its criteria, with their `R<n>`, are `Done when`; its part of the study is `Where it reaches`; its decisions, and the OK (the role and the date), are answered `Questions`. No study or requirements file beside it. Then `task-briefs.py push <card-key>…` (exit codes: [`task-full.md`](../../../snippets/task-full.md) § *Board comments*). Without the flag, offer it at the end.

```
## /analyze-task: <slug>   [Spec-ID: <slug>-<4char-hash>]
Spec: specs/<date>-<slug>.md   ·   Open questions: <each, with its options>
Checked: <1–8>
Next: /add-feature specs/<date>-<slug>.md
Status: AWAITING CONFIRMATION (gate between 4a + 4b) | INSUFFICIENT BRIEF | EPIC (split suggested) | COMPLETE
```

One next command only: `/add-feature specs/<file>` (`--plan` to stop before edits), or after filing: a person moves the cards to a pick list, then `/task next --drain`.
