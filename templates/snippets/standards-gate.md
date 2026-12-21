---
purpose: The all-tier standards gate every build command runs — select the engineering-baseline rows the change fires, carry them into the plan as constraints, and close each with evidence before the run may report success.
---

# Standards gate — all tiers

A build command's other gates ask whether the new code **looks like** its siblings. This one asks
whether it **meets the baseline** — uniqueness, idempotency, timeouts, authorization, states,
tests — whatever the siblings do. It runs at every tier: the tier decides how much ceremony a
change gets, never which standards it may skip.

The rows live in [`governance/engineering-baseline/`](../governance/engineering-baseline/README.md)
— read its `README.md` once for the row format, verdicts and precedence. In a project it is installed
at `.claude/templates/governance/engineering-baseline/`, beside this file.

## Step 1 — Select (before Generate)

1. Read the baseline files that apply: `architecture.md` and `quality-gates.md` always; then
   `backend-api.md`, `web.md` or `mobile.md` by `PROJECT_KIND` (both halves for `mixed`); and
   `data.md` whenever the change touches a schema, entity, migration, query or repository, or a
   route or request path that reaches the database.
2. Keep every row whose **Fires when** matches what the change does — never the tier. A row you
   considered and set aside goes on one line, `Considered, not fired: SEC-01, API-7 — no new entry
   point`, not into the ledger. **Project-level rows** (Fires when = *project-level*) never enter a
   change's ledger: the detector (Step 2) reports them once, as one line.
3. Carry the fired IDs into the plan as constraints — a trivial run writes one line:
   `Baseline: DATA-1, DATA-2, SEC-01, SEC-04, API-9, QG-1`.
   **The project's own rules ride along.** Read `ai/conventions.md` and `.claude/rules/` (and
   `ai/_convention-cheatsheet.md`, its summary) for rules the change touches, a performance or a
   security section above all. A project rule binds like a row: carry it into the plan by its
   `file:line`, and close it in the ledger. A project rule stricter than a row wins; a looser one
   never loosens the row.
4. **Check what you are about to mirror.** If the sibling you copy, or the V1 code you port,
   violates a fired row — no unique constraint on the email, no timeout on the client, no 403
   test — say so here. The default is to fix it in this change; if that is out of scope, the row
   will close `UNMET` with a follow-up. It is never a shape to copy.

## Step 1b — The two reviews the change triggers (every tier)

Security and performance are not closed on the builder's word. Whatever the tier, the diff
decides whether each review runs, and the review's verdict is the evidence for its rows. Both read
the **working tree**, the branch's commits and what is not committed yet: the gate runs before
the commit.

| Review | Runs when the diff… | Closes |
|---|---|---|
| **Security** — `/security-audit --working-tree --run=<run-id>`; it dispatches `@security-auditor` and each specialist reviewer whose signal fired, each saved as `ai/runs/<run-id>/reviews/<agent>-security.json` | adds or changes an endpoint or an action on one, a query or a read path, a write, an external call, an upload, a webhook or queue consumer, auth, role, permission or tenant-context code, security config (CORS, cookies, sessions, headers), a log line carrying user data, raw HTML rendered from data, a URL or redirect built from data, or anything that stores or sends a credential; or whenever a row in its *Closes* column fired | SEC-*, DATA-11, QG-3, WEB-7, WEB-15, OBS-5, and the project's security rules |
| **Performance** — `@performance-optimizer` (performance pack, when installed) as a lens on the diff, its verdict in `ai/runs/<run-id>/reviews/performance.json` or the command's review record | adds or changes a query, a route that reaches the database, an index or a migration, a request a screen sends, a poll, badge or heartbeat, a new route or a heavy dependency in a bundle; or is made for speed; or whenever a row in its *Closes* column fired | DATA-5, DATA-12, DATA-14..DATA-18, WEB-10, WEB-13, WEB-14, QG-16, and the project's performance rules |

- A fired row of these families closes `MET` only with the review's verdict cited. The builder's
  own `file:line` is the input to the review, not its result.
- **Security** ships in an always-on pack. A security review that cannot run closes its rows
  `SKIPPED — unreviewed (security)`, and the run is INCOMPLETE: the builder never grades its own
  diff in place of the review.
- **Performance** ships in the performance pack, which setup installs for every project with a
  database or a UI. Where it is not installed, the performance rows close `SKIPPED — unreviewed
  (performance pack not installed)` and the run is INCOMPLETE, naming the install that closes it
  (`/setup-project --include=performance`), the same contract as every other missing reviewer.
- A finding is fixed in this change and the review re-runs on the fix alone; a finding the person
  defers closes its row `UNMET` with the follow-up.
- **One security review per change.** At every tier the security review is this `/security-audit
  --working-tree` run and its `reviews/<agent>-security.json`. A command's panel does not dispatch
  `@security-auditor` or a specialist reviewer beside it; T3 adds its `threat-model.md` on top. A performance lens a command's panel already ran on this diff is
  cited, never run twice.
- `/security-audit`'s verdict maps as `GO` → `MET`, `GO-UNVERIFIED` → `SKIPPED — unverified: <the
  probe it names>`, `NO-GO` → `UNMET` until each BLOCKER is fixed and the review runs again. A
  triggered review that answers `n-a — nothing changed` read the wrong scope (the trigger means
  something changed): its rows close `SKIPPED — unverified: scope empty`, never `n-a`.

## Step 2 — Close (after Validate, before the Output block)

One ledger row per fired ID:

| ID | Verdict | Evidence |
|---|---|---|
| DATA-1 | MET | `prisma/schema.prisma:41` `@@unique([tenantId, email])` · `users.spec.ts` "rejects a duplicate email" ran green |
| RES-3 | n-a | no outbound call in this change |
| SEC-04 | UNMET | no 403 test for a non-owner — follow-up filed |

- **Verdicts:** `MET <evidence>` · `n-a <reason>` · `UNMET` · `SKIPPED — unverified: <command a
  reviewer must run>`.
- **Evidence** is a `file:line`, a named test that **ran green** — in this run, or in the CI run
  for this commit — or a command's output. A claim, a plan line or "follows the sibling" is not
  evidence.
- **Which tests run here is the test level's call** — [`test-level.md`](test-level.md): resolved
  from the request's last word before Generate, the project's `.claude/testing.json` supplying the
  commands. A test row the level did not run closes `SKIPPED — unverified`, never `MET`.
- **One line per piece of evidence.** Rows closed by the same evidence share a ledger line —
  `RES-2 · RES-3 · RES-4 | n-a | no outbound call`; the hooks and CI rows (QG-7, QG-8, QG-12) close
  together on `hooks + CI green`.
- **Reuse, don't re-judge.** Where the command's own gate already produced a verdict for an ID —
  the production-readiness ledger, a reviewer's table, the spec-conformance gate — cite that
  verdict as the evidence.
- A `hook:` row is closed by the hook's result, not by re-running its check by hand.
- **Run the detector on the change.** `python3 .claude/scripts/standards-check.py . --changed=<base>`
  (the project's own copy; `~/.claude/scripts/standards-check.py` where an older setup lacks it)
  reads the files this change touched for the rows a machine can decide — DATA-1, DATA-9, RES-3,
  OBS-5, WEB-2, WEB-3, QG-7. The Stop hook's `gate-check.py` runs the same detector and records it
  as `.claude/evidence/<sha>/G7-standards.json`; when that record is for this tree, cite it
  instead of re-running. Its output is the evidence for those rows; an OPEN line there is
  `UNMET` here unless this change fixes it or `.claude/standards-check.allow` records why it does
  not apply. Run once without `--changed` for the `Project baseline:` line (the project-level
  rows RES-1, RES-5, OBS-4, SEC-05, QG-13, and the repo-wide totals).

**The requirement list closes here too.** When the change has a `requirements.md`
([`study-before-build.md`](study-before-build.md) § 6) — in the record folder, or the run folder of
a direct run — every numbered line is ticked `built` (`file:line` + the test that holds it),
`question` with its answer, or `skipped` (approved by a role or a name, with the date) — ticked by the builder, checked by a
reader who did not build it; and
`python3 .claude/scripts/requirements-check.py <folder>/requirements.md` (`~/.claude/scripts/` where
the project has no copy; the file, not the folder — a folder is a card's and is checked for its run
record too, `card-run-record.md`) exits 0. A non-zero exit makes the run INCOMPLETE, naming each open line. Whatever the
build left out — a "not done" in a PR body, a notes file, a slice's report or a `Follow-ups:` line
— is copied to the list as it is read and said to the person in that turn, as a question: it is
never the record. A command that splits the work (lanes, slices, a plan's executors) hands each
piece the lines it owns and gets each back `built` or `question`.

Under `/task` (a dispatch carrying `card=`), the routed command fills each line's status and
evidence and returns them; the independent ticking and the check are `/task` Phase 6's, after the
command returns, so the command's own run is not INCOMPLETE for want of a reader it cannot be.

**Pre-existing is not UNMET — unless you touched it.** A gap this change neither introduced,
touched nor copied (the project has no SAST job; the DB pool has no statement timeout) goes under
`Pre-existing (not this change)`, and does not make the run INCOMPLETE. A gap in code this change
edits, or in the sibling / V1 it mirrors, is this change's — that is how a lost unique constraint
shipped.

**Verdict:** every row `MET` or `n-a` → the command may report success. Any `UNMET` or `SKIPPED`
→ the run is **INCOMPLETE**, each open row named with its next action. An honest INCOMPLETE is a
valid ending; a COMPLETE over an open row is not.

## Precedence

Mirroring governs shape — naming, layout, error type, DI, file placement. The baseline governs
what the code must guarantee. When they disagree, the baseline wins, and the disagreement is
reported in the Output, not resolved silently. A V1 that lacked a guarantee does not license V2
to lack it.

## Output line

`Standards gate: <N> fired — <M> MET · <K> n-a · <U> UNMET · <S> SKIPPED` followed by the ledger,
then `Considered, not fired: …`, `Pre-existing (not this change): …` and
`Project baseline: <standards-check.py summary line>`. A typical change fires five to fifteen rows.
