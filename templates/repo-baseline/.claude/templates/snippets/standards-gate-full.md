---
purpose: The full path of the standards gate, on a person's word or for a T3 run - the ledger, the two whole reviews, and how their verdicts map. standards-gate.md is all an ordinary change needs.
---

# Standards gate, the full path

[`standards-gate.md`](standards-gate.md) runs first. This page adds to it only when a person asked for the full path
(`--path=full`, a T3 run, a security or performance audit of the change).

## Selecting

- Both stack halves for a `mixed` project. `data.md` whenever the change touches a schema, entity, migration, query or
  repository, or a route or request path that reaches the database.
- A row considered and set aside goes on one line: `Considered, not fired: SEC-01, API-7: no new entry point`.
- Project-level rows (RES-1, RES-5, OBS-4, SEC-05, QG-13) never enter a change's ledger. Run `standards-check.py` once
  without `--changed` and print its summary as `Project baseline:`.
- A project rule from `ai/conventions.md` or `.claude/rules/` binds like a row, by its `file:line`. The stricter wins.

## The two reviews

Both read the working tree: the branch's commits and what is not committed yet.

| Review | Runs when the diff… | Closes |
|---|---|---|
| **Security**: `/security-audit --working-tree --run=<run-id>`, each reviewer's report in `ai/runs/<run-id>/reviews/<agent>-security.json` | adds or changes an endpoint or an action on one, a query or read path, a write, an external call, an upload, a webhook or queue consumer, auth, role, permission or tenant code, security config (CORS, cookies, sessions, headers), a log line with user data, raw HTML from data, a URL or redirect from data, or anything that stores or sends a credential; or fires a row in *Closes* | SEC-*, DATA-11, QG-3, WEB-7, WEB-15, OBS-5, the project's security rules |
| **Performance**: `@performance-optimizer` (performance pack, when installed) on the diff, its verdict in `ai/runs/<run-id>/reviews/performance.json` | adds or changes a query, a route that reaches the database, an index or a migration, a request a screen sends, a poll, badge or heartbeat, a new route or a heavy dependency in a bundle; is made for speed; or fires a row in *Closes* | DATA-5, DATA-12, DATA-14..DATA-18, WEB-10, WEB-13, WEB-14, QG-16, the project's performance rules |

- These rows close `MET` only on the review's verdict. The builder's own `file:line` is its input, not its result.
- One of each per change. No `@security-auditor` or specialist runs beside the security review; a performance reading the
  command already had is cited, not repeated. T3 adds its `threat-model.md`.
- `GO` is `MET`. `GO-UNVERIFIED` is `SKIPPED — unverified: <the probe it names>`. `NO-GO` is `UNMET` until each BLOCKER is
  fixed and the review runs again on the fix. `n-a — nothing changed` read the wrong scope: `SKIPPED — unverified: scope empty`.
- A review that cannot run closes its rows `SKIPPED — unreviewed (security)`, or
  `SKIPPED — unreviewed (performance pack not installed)` with `/setup-project --include=performance` as the next step.
  The run is INCOMPLETE.
- A finding the person defers closes its row `UNMET` with the follow-up.

## The ledger

| ID | Verdict | Evidence |
|---|---|---|
| DATA-1 | MET | `prisma/schema.prisma:41` `@@unique([tenantId, email])` · `users.spec.ts` "rejects a duplicate email" ran green |
| RES-3 | n-a | no outbound call in this change |
| SEC-04 | UNMET | no 403 test for a non-owner, follow-up filed |

- Rows closed by the same evidence share a line. The hook and CI rows (QG-7, QG-8, QG-12) close on `hooks + CI green`; a
  `hook:` row is closed by the hook's result.
- A verdict a command's own gate already gave for an ID is cited, not judged again.
- Which tests run is [`test-level.md`](test-level.md)'s call. A test row it did not run is `SKIPPED — unverified: <command>`.
- `standards-check.py` decides DATA-1, DATA-9, RES-3, OBS-5, WEB-2, WEB-3 and QG-7. The Stop hook writes the same result
  to `.claude/evidence/<sha>/G7-standards.json`: cite it when it is for this tree. A row that does not apply is recorded
  in `.claude/standards-check.allow` with its reason.

## The requirement list

For a change with a `requirements.md` ([`study-before-build.md`](study-before-build.md) § 6): each numbered line is `built`
(`file:line` and the test that holds it), `question` with its answer, or `skipped` (approved by a role or a name, with the
date). The builder ticks it and a reader who did not build it checks it. Then
`python3 .claude/scripts/requirements-check.py <folder>/requirements.md` exits 0 (`~/.claude/scripts/` where the project has
no copy; the file, not the folder). A non-zero exit is INCOMPLETE, each open line named.

What the build left out (a "not done" in a PR body, a slice's report, a `Follow-ups:` line) is copied to the list as it is
read and said to the person in that turn, as a question. A command that splits the work gives each piece its lines and gets
each back `built` or `question`. Under `/task`, the routed command returns its lines filled; `/task` does the checking.

## Output

`Standards gate: <N> fired — <M> MET · <K> n-a · <U> UNMET · <S> SKIPPED`, the ledger, then `Considered, not fired: …`,
`Pre-existing (not this change): …` and `Project baseline: …`. Any `UNMET` or `SKIPPED` is INCOMPLETE, never COMPLETE.
