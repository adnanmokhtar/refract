---
purpose: The rare cases of /fix-bug, each opened only when its case comes up — plan and resume, the emergency fix, the full path with its run record, the table of why a live failure stayed unseen, and the postmortem.
imported-by: templates/repo-baseline/.claude/commands/fix-bug.md + templates/packs/backend/commands/fix-bug.md.
---

# /fix-bug: the cases that need more than the page

The page is enough for a bug. Open one section here when the page sends you to it, and only that one.

## Plan and resume

**`--plan`** ([`plan-flag.md`](plan-flag.md)): do the page up to the named cause, change no code, and keep the cause, its
site and the proof in `ai/runs/<run-id>/diagnosis.md` (run id `<YYYYMMDD>-<slug>-<4hex>`). Then write the plan file and
stop. Its steps are in this order: the failing test, its recorded red run, `acceptance.json` written and locked, the fix,
the recorded green run. Its last step is `/fix-bug --resume=<run-id>`. The answers already given go in its `## Context`;
an open question stays a question there.

**`--resume=<run-id>`**: go on in the run's worktree, at the first of these that is missing:

1. `ai/runs/<run-id>/diagnosis.md`;
2. a red run of the new test in `.claude/evidence/test-runs.jsonl`, then a locked `ai/runs/<run-id>/acceptance.json`;
3. a green run of the same test after it: the fix;
4. `ai/runs/<run-id>/verdict.json`: the verifier;
5. the record folder.

Do not study or ask again. With `record=`, first copy `brief.md` from there into the run folder, and move any pick in it
to `decision.md`. No run folder (another machine): start again at § *The full path* step 1, with the approved brief. The
worktree holds no unfinished code (that is only on `wip/<branch>`), so the test still fails before the fix.

## Emergency fix

Opened by `--fast`, typed by the person, while production is broken. The smallest right fix ships now and the rest follows
on a ticket. It never goes with `--plan`.

| Step | In an emergency |
|---|---|
| Branch | `hotfix/<slug>`, cut from the branch production runs, never from unshipped work |
| Before the fix | one line: the cause and the fix. No wait, unless it holds an open question |
| Test | one test of the broken path, red for the diagnosed reason before the fix, green after |
| Fix | the least that works, about 50 changed lines at most |
| Same fault elsewhere | written down for the ticket, not chased here |
| Review | `code-reviewer`, and `security-auditor` when the fix touches auth, tenant or stored data. Both answer before the merge |
| PR | `[HOTFIX]` in the title and the label. The text says who is hit, what stops it, and links the ticket |
| Ticket | filed **before** the merge: both searches with their count, the test widened to the class, the failures entry, the fix carried back to the main line where it differs |

- The cause, not the symptom: a `catch` that hides the error is a new bug.
- **Stop and say this is not an emergency fix** when the least fix passes about 50 lines, touches a library many callers
  use, or needs a schema migration. It is then an ordinary fix, at its real size.
- Production is down and nobody typed `--fast`: put the least thing in place that stops the harm, then do the ordinary fix.
  Say the cause and the fix first, and wait as the page says.

## The full path

Opened by `record=` in the call (`/task` on its full path), or by a person who asks for it. The page's steps stay; each of
these is added at its step. Other files name the steps by the names in brackets.

1. **Open the run** (Phase 1): `ai/runs/<run-id>/`. With `brief=approved`, copy `brief.md` and `study.md` from `record=`,
   and do not study or ask again. Without it, run [`study-before-build.md`](study-before-build.md) § 0–6, print the brief,
   and wait as [`ask-policy.md`](ask-policy.md) says. An open question is asked, never assumed.
2. **Keep the record** in `record=` as you go, by [`card-run-record.md`](card-run-record.md): `run.json` with the tier and
   its reason, the `dispatch` from `brief.md`'s last `dispatched:` line, each stage with its `head` as it ends, and the
   `run_id`. A resume (`--resume=` or `resume=1`) adds to it and rewrites nothing.

   | Tier | When |
   |---|---|
   | `trivial` | one site, one file that is not a test, the cause plain from the report. A second hit promotes it |
   | `standard` | two or more sites, or a cause that took reading two files |
   | `heavy` | a shared library, a race, a schema migration, or security, privacy or data loss. Adds an ADR for a new defensive pattern |

3. **The cause** (4b) goes to `ai/runs/<run-id>/diagnosis.md`.
4. **The red run** (4c) is a `red` stage with its `cmd`, before any line of the fix. Then write
   `ai/runs/<run-id>/acceptance.json` ([`acceptance-contract.md`](acceptance-contract.md)): one `kind: "regression"`
   criterion, `WHEN <the steps> THE <system> SHALL <the expected behaviour>`, with its test and command, and one for each
   further site fixed. Lock it: `.claude/scripts/lock-acceptance.sh <run-id>`. The fix never touches a locked test.
5. **The design read** (4d), above `trivial`: the cause, every site, the fix's shape and where its guard lives go to
   `design.md` in `record=`. `@plan-critic` reads it before the first line of the fix. A decision card and its pick go to
   `ai/runs/<run-id>/decision.md`. A new dependency is read by `security-auditor` before it is installed; not installed:
   `UNREVIEWED(dependency)`, `INCOMPLETE`.
6. **What the fix writes in the project** (Phase 5: the failures entry, the changelog, a changed rule, a pattern, an ADR)
   is committed **before** the last review. A commit after it is refused.
7. **The review** (4e) is `card-run-record.md` § 5: one round of the whole panel at every tier, then one reader of the
   fixes. The panel is `code-reviewer`, `test-reviewer` (does the test catch the class, not one input?) and the reader of
   every area touched, each when its pack is installed:

   | Touched | Reader |
   |---|---|
   | server logic | `api-reviewer` |
   | a query, an index, a migration | `schema-reviewer`, `query-optimizer` |
   | a route, a read or write path, an outbound call, auth, permission, tenant or AI code | `/security-audit --working-tree`, once: it sends `security-auditor`, `auth-reviewer`, `tenant-isolation-reviewer` and `llm-security-reviewer` itself |
   | a query, a route that reaches the database, a request a screen sends | `performance-optimizer`, on the diff |
   | a call between services | `resilience-reviewer` |
   | a status change; money, stock or a balance; a forward action or its undo | `workflow-integrity`; `domain-model-auditor`; `business-auditor` (business pack) |
   | telemetry | `observability-reviewer` |
   | payment code | `code-reviewer` with the `payment-review` lens |

   Each is sent with the Agent tool and the `run_id`, and ends with its `refract/findings/v1` object. `persist-review.sh`
   stamps it under `ai/runs/<run_id>/reviews/`; nobody else writes there. Every finding is a line of `review.md`:
   `fixed <sha>`, `decided — <reason>` or `asked — <where>`. A BLOCKER blocks. Nothing is posted on a PR before
   [`posting-bar.md`](posting-bar.md) lets it through. A reader that is not installed is
   `UNREVIEWED(<axis>)`, and the run is `INCOMPLETE`.
8. **The verdict**, last, on the final code: `@verifier` in `acceptance` mode, with a [brief](delegation-brief.md) that
   holds the `run_id`, the contract, the touched paths and the report as it came, never the cause's write-up or yours. The
   fix is verified only by a fresh `ai/runs/<run-id>/verdict.json` that says `PASS`, signed `verifier`. Not installed:
   `UNREVIEWED(diagnosis)`, `INCOMPLETE`.
9. **The standards gate** ([`standards-gate.md`](standards-gate.md)) closes every baseline row the fix fires, `QG-2` always.
10. **A run without `record=`** also keeps the record of `study-before-build.md` § 9 in
    `ai/features/<YYYY-MM-DD>-<slug>/`, with its line in `ai/features/_index.md`, and ends with `/learn-from-task` where the
    learning pack is installed.

## Why nobody saw it

Opened by a live failure (an error, a timeout, a lost job) that no log, metric or alert showed. A wrong number on a screen
is not this case: the test holds it. Ask what would have had to be true for someone to notice, and close **every** row that
applies.

| How it stayed unseen | What closes it | What it costs | Not this |
|---|---|---|---|
| **caught and dropped**: a `catch` that logs nothing, or at `debug` | an `error` log with its fields, and a counter on that branch | about one line each time | an alert: there is no signal yet to alert on |
| **seen one by one, never added up**: a `500` among thousands | an alert on the rate, not on the event | upkeep, and a real decision to wake someone | another counter: one exists and nothing reads it |
| **inside a call you cannot see**: another service or provider | a trace span on that call, with its status and the peer | trace volume; sample from the tail, or the failed request is the one dropped | a log line at the call: it says you called, not what happened |
| **slow, not wrong** | a latency histogram on that operation, and a deadline to hold it to | one histogram; never label it by user, tenant or id | an average: it hides exactly this |
| **only for one tenant, plan or flag** | one label with a bounded set of values, on the metric you have | the series count times the label's values | a label for each id |

- Dropped **and** never added up needs the log, the counter and the alert. The alert alone closes nothing.
- It was logged, counted and alerted, and a person misread it: the gap is the runbook, or who the alert goes to. Say so and
  add nothing.
- `/add-telemetry` does it when the observability pack is installed. Otherwise add it here with the project's own logger,
  metrics and tracing, and name in the PR what you added. A gap is never reported closed by a command the project does not
  have.

## Postmortem

Opened when production went down, or data was lost or exposed. Data lost or exposed: tell the person at once, before the
file. After the fix, write `ai/audits/<date>-<slug>.md`: the timeline (started, seen, eased, solved), the cause, what helped
it happen, what went well and badly, and each action with its owner. It looks at systems, not people.
