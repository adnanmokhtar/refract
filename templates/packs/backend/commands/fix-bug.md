---
description: Use when something is broken, crashes, regressed or gives a wrong result. Finds the root cause, writes the failing test first, fixes every place with the same fault, reviews once.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /fix-bug <what is wrong> [--plan | --fast | --resume=<run-id>] [test word]

The cause, a failing test, the fix everywhere it lives, one review. **This page is all a bug needs.** Open
[`fix-bug-full.md`](../../../snippets/fix-bug-full.md) only for these, at the section named:

- `--plan`, `--resume=<run-id>`: § *Plan and resume*
- `--fast`, typed by the person, production is broken now: § *Emergency fix*
- `record=` in the call, or a person asks for the full path: § *The full path* ([`card-run-record.md`](../../../snippets/card-run-record.md))
- a live failure (error, timeout, lost job) that no log, metric or alert showed: § *Why nobody saw it*
- production went down, or data was lost or exposed: § *Postmortem*

## 1. A bug, or a recorded rule?

1. Write down what is seen, what should happen, the steps, how often, since when, how bad, and where (environment,
   version, device, user, tenant). What the code and logs cannot tell you is one question, asked once.
2. **A rule in `ai/business-rules.md` says today's behaviour is meant:** not a bug. Quote it, ask "keep it, or change
   it?", write no code, end `NOT A BUG — <the rule>`. A change is `/add-feature`.
3. A guard in the code that no rule records may be deliberate: look for why (comment, test, decision, `git log -S`).
   Nothing says: ask "is this intended?", never decide it alone.
4. Not wrong behaviour (a new ability, a nicer look): name the command that owns it, and go on only if the person insists.

## 2. Size, then sensitivity

**Size is what the fix reaches**, never its line count. One that grows takes the next size.

| | What it is | Before the fix |
|---|---|---|
| line | a wrong text, value or clear condition, in one place | nothing; you try it, nobody reads it |
| small | one known place | cause and fix, in a few lines |
| medium | one cause in several places or layers | the same, and the places |
| large | a shared library, a race, a rule that meets many others | the same, in slices that each work alone; `plan-critic` reads it |

**Sensitivity is separate.** Does the fix alter a figure of money, who may do what, or the database's shape? Only then
`Sensitive: money — <which figure>` (or `permission`, `schema`). A security hole, or one tenant or person seeing
another's data, is `permission`. **What the fix touches picks its team** ([`change-team.md`](../../../snippets/change-team.md)).

## 3. On the backend

- **Evidence before any theory:** by id or time, the whole log flow (`log-tail-method`); for a route, `/trace-flow`;
  when one environment only fails, `env-diff` (key names, never values), versions and migrations; for a schema,
  `schema-diff`; when slow, `profile-endpoint` and `n-plus-one-scan` (database pack). Then the area's pattern
  in `ai/patterns/`, and `error-handling.md` when the failure's answer changes.
- **The test** goes through the app's real start-up, never a hand-built one, with the class's cases from
  [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Backend.
- **The search of § 6** is the owning detector's own, with its read step: `validation-boundary-scan`, `edge-error-scan`,
  `http-contract-scan`, `wire-format-scan`, `job-lifecycle-scan`, `state-transition-scan`. Name the real source
  roots: a missing folder reads as zero hits.
- **The tenant** of a query, cache key, job or event comes from the session, never the request.
- **The review:** call a changed route with `endpoint-test-method`; give `code-reviewer`
  `lens: .claude/lenses/review-backend.md`, and `payment-review` for payment code.

## 4. Reproduce, then name the cause

1. Make it happen: the exact steps, the same environment, real-shaped data and load. Read the code the symptom names end
   to end, a sibling that does it right, `git log -10 -- <file>`, `ai/core/invariants.md` and `ai/failures/_index.md`.
2. **It will not reproduce:** list what you ruled out, add the log or metric that will catch the next one, end
   `INCOMPLETE`. Never ship a guess. The record is right and the reporter looked elsewhere or misread the rule: no code;
   answer with the right steps and what the record shows.
3. Follow the wrong value back to where it is born. Write the cause in **one sentence with its `file:line`**, proved by a
   trace, a log line, a row or a run, never "likely". Not found: `@bug-investigator`, when installed.
4. Say in the chat the cause, what changes, every place, and whether records already saved wrong are
   repaired. Go on; stop for an OK only when `askPolicy.plan` is `approve`.

## 5. The failing test, then the least fix

1. Write the test **before** the fix, at the level where the cause lives, with no sleep, real clock or unseeded
   randomness. It asserts what the report expects, not a stand-in, and covers the class: null, empty, the boundary.
2. Run it: `bash .claude/hooks/test-lane.sh record '<cmd>'`. It must **fail for the reported reason**: read the output; a
   broken import is not that. No line of the fix before this red run, at every size and test level, `no-test` included.
3. Then the least change that passes, at the cause, as its siblings do. A `catch` that hides the error or a longer
   timeout is not a fix. A missing guarantee is closed by its mechanism: a duplicate by a unique constraint and its
   conflict answer, never check-then-insert; a hung call by a timeout. Clean up nothing else. **The fix never edits the
   test that proves it**; correct a wrong test first and see it red again.
4. A new dependency, store, queue, cache, job or pattern: only when nothing here will do, after a decision card
   ([`decide-before-change.md`](../../../snippets/decide-before-change.md)) and an ADR. Check a dependency's upkeep, licence, size and
   supply chain before the install.

## 6. The same fault elsewhere, at every size

Search twice: **the wrong expression itself**, or the missing guarantee, across the code; and **every place of the thing**: each list, filter,
report, print, export, log and portal that shows or counts it. The same wrong behaviour is a hit, whatever its code
looks like. When the cause depends on outside data, measure each sibling against that data, not by its code.

Each hit is fixed here, explained (one line: why it differs), or a follow-up with its ticket. It does not merge until
`N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](../../../snippets/fix-bug-core.md) § 2). The same expression is the
same bug: fix and test it without asking. A hit that serves another kind of customer, or needs a different fix, is a
question. Search again after the fix: fixed sites are gone, new hits join the count.

## 7. Checks once, one review

1. Record the same test again, now green. Then, side by side, once: the project's one command (`.claude/testing.json`
   `card`), else the type check, lint and tests of what you touched. The full suite runs only on the person's word.
2. Try the reported steps yourself, on every layer the fix crosses. Keep the screen's picture.
3. `card-file.py team --size=<size> --sensitive=<kinds> --base=<base>` (`.claude/scripts/`) names the readers and the files of each; send them all
   in one message, once, with the report as it came, the places, both runs; `app-tester` walks the reported steps.
   They run no suite. The one who holds the whole fix answers (none named: you do, on your own diff): does the test state what the report expects, and was it red for that
   reason; is the change at the cause, or does it hide the symptom; is a place missed; can another layer (a retry, a
   cache) still trigger it; can it lose data, do a thing twice, or show one tenant another's; does it trust anything a
   user sends; does it slow down as data grows; was anything changed that nobody asked for?
4. Fix every finding kept, in one round, then together, once: the checks, the tester's script again, and on a medium or large fix one `code-reviewer` on the fixes. A reader
   not installed is `UNREVIEWED(<axis>) — <agent> not installed`, and the run `INCOMPLETE`: never grade your own fix.

## 8. Close

1. A changed rule: `ai/business-rules.md` edited and `ai/business-rules-history.md` appended, same commit.
2. `ai/failures/_index.md`, where kept: `### <YYYY-MM-DD> — <slug>`, the exact cause, the fix, what not to try again. One
   line in `ai/dynamic/changelog.md`. The same class twice: propose the lint or rule that stops it.
3. The PR text carries the cause, the count and the test. Report:

```
Status:      COMPLETE | INCOMPLETE — <what is unproven, the next action> | NEEDS_INPUT | NOT A BUG — <the rule>
Size:        <size> · Sensitive: <none | which>
Cause:       <path>:<line> — <one sentence>
Fix:         <files> — <one line>
Runs:        red <ts> `<cmd>` exit <n> · green <ts> exit 0
Same fault:  found <n>, fixed <n>, explained <n>, follow-up <n, tickets>
Review:      <reader>: <n> found, <n> fixed
```

`COMPLETE` only when the test was red before the fix and green after, and the count holds.

**Stop only for** a fix that needs another repository, a caller that relies on the old behaviour as a business rule, or a
question nothing answers; hold that piece, fix the rest. A migration is written and tested, never run on real data. A
merge and a release are the person's.
