---
name: acceptance-criteria
description: 'Pattern: Acceptance Criteria (falsifiability, the coverage grid, non-functional bounds, one criterion per claim)'
kind: ai-pattern
pack: product
---

# Pattern: Acceptance Criteria

> **Hard rule.** Each criterion names the observation that would prove it FAILED. Each number has a unit, a percentile where it varies, a place where it is measured and a load. Each requirement is checked against eight cells: empty, partial, error, boundary, concurrent, permission, migration, reversal; each is stated or ruled out.

**Use it** for anything that will be estimated or built, or when "done" was disputed.
**Do not** for a trial whose result is a decision (state the question and the time limit), or a defect whose right behaviour is already written.

**Halt** when nobody is named as the actor; when a change to an existing screen does not say what that screen does today; when a criterion rests on a standard nobody can open (`DEFERRED`, never passing).

## Four tests

| Test | Fails when |
|---|---|
| can it be proved false? | no observation could |
| can it be checked without asking the author? | it needs their intent |
| is it bounded? | an adjective stands where a number belongs |
| is it one thing? | "and" joins two claims, so it passes when half is met |

## What to write instead

| Written | Write |
|---|---|
| fast, easy, robust | a number, a percentile, where measured, under what load |
| properly, as expected | the behaviour, or the named standard |
| "should be able to" | what is seen when they do |
| "handles errors gracefully" | one criterion for each named failure and its result |
| "the user understands" | something that can be seen, or move it out |
| "same as X" | what X does |
| "just show the latest" | the rule that picks which one |

A number alone is not a bound: "in 2 seconds" says nothing about which percentile, measured where, with how many rows.

## Eight cells

| Cell | Ask |
|---|---|
| **empty** | first run, a list with nothing in it |
| **partial** | something optional is missing |
| **error** | each failure by name, and what is seen |
| **boundary** | first, last, exactly at the limit |
| **concurrent** | two people on one record: who wins? |
| **permission** | someone not allowed: what do they see? |
| **migration** | records made before this change |
| **reversal** | undo, cancel, delete, revoke, refund |

Reversal is the one most often left empty, and the dearest to add later.

A list, search, import, export, report or job also needs its usual volume, its largest volume, its time, and **what happens above the largest**: queue and notify, refuse with a message, or page.

## Example

> Before: "Export should be fast and handle errors properly."
>
> **AC-EXPORT-1** Given 10,000 orders, when the owner exports, then the file is ready in 30 s at p95, measured from the click to the download link, with 5 exports running.
> **AC-EXPORT-2** Given more than 50,000 orders, then the export is queued and an email with the link is sent.
> **AC-EXPORT-3** Given storage is down, then the page says the export failed and offers Retry, and no email is sent.
> **AC-EXPORT-4** Given a viewer without `orders.export`, then the server answers 403 and the button is not shown.

Each requirement is backed by evidence, labelled an assumption, or required by law, security or groundwork, and names the metric it moves or says that it moves none.

## Mistakes

- Written after the code, describing what was built.
- Fifteen lines for the good path and one for errors.
- Scope that lists only what is in.
- A criterion hidden in a paragraph ("it should also…").

`acceptance-criteria-check` runs the four tests and joins each id to a test; `/audit-requirements --spec` refutes its rows. Upstream: `problem-framing.md`. Actions with no opposite: `missing-counterparts` (business pack).
