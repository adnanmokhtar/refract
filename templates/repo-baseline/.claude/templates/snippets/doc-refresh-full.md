# `/doc-refresh`: the rarer modes

## 1. `--from-audit=<report>`: close findings, the check failing first

**Input.** The named report, or the latest `ai/audits/<date>-docs.md` (ask which when several fit), and its `## What to do next` list; or finding ids in it; or one finding stated with its `path:line`, class and evidence. None of these: stop and offer `--audit`. Rows owned by another pack are not touched here.

**Order.** MUST FIX, then SHOULD FIX, then OPTIONAL. Within each, the cause with the most places first.

For each finding:

1. **See it fail.** `python3 -I <doc-drift-scan>/scripts/doc-claims.py . --recheck=<id>` (exit 1: still wrong), or its class's own check: the container step, the compiler, the doctest, the docs gate. Exit 0: record `already closed`. A refuted row is never patched; an unconfirmed one is settled first.
2. **Which side is wrong?**
   - Usually the code is right: edit the doc.
   - **The doc is the contract** (a spec-first API file, a published reference, a public tool's flags, a promise an ADR makes): **stop**. Record `routed → /fix-bug` (or `/backend-fix` when the backend pack is installed) with both ends. Never edit the doc to match.
   - The doc is generated (release-please, changesets, git-cliff, semantic-release, TypeDoc, a CLI's help): fix the source, regenerate in a scratch copy, compare, commit only the output.
   - A doc comment: change comment lines only; `git diff -U0` proves it.
3. **Edit only** `docs/**`, `README*`, `CHANGELOG*`, `CONTRIBUTING*`, `ai/**` runbooks and decisions, and the site's menu files (`mkdocs.yml` nav, `sidebars.*`, `SUMMARY.md`). Anything else: stop and route.
4. **See it pass.** The recheck exits 0; `--claim=<value>` prints no row in any doc, translations included; the check that should have caught it passes. The new sentence must itself be true.
5. **A docs gate** (DL-4, DC-4): plant a broken link, anchor or sample in a `$TMPDIR` copy, run the gate as configured, see it fail, delete the copy.
6. **Record** the row in `ai/audits/<date>-docs-fix.md`.

```
| Finding | Class | Recheck before | Edit | Recheck after | Class re-run (--claim) | Gate | State |
|---|---|---|---|---|---|---|---|
| D-03 | DR-3 | <id> exit 1 | README.md:41, CONTRIBUTING.md:18 | exit 0 | 0 rows | --check exit 0 | closed |
| D-07 | DA-1 | <id> exit 1 | none | | | | routed → /backend-fix (the spec is the contract) |
```

A row that never failed first, or whose class re-run still prints rows, is not closed. `N_found == N_fixed + N_explained + N_followup` ([`fix-bug-core.md`](fix-bug-core.md)). Commit per finding only where the repo allows it: `docs: <what the reader was told wrong> (<id>)`. Then run `--audit` on what you touched: the verdict must not get worse. End with `Re-audit: <was> → <now>`, `Status: COMPLETE | INCOMPLETE` and `## What to do next`.

**Ask first** (as [`ask-policy.md`](ask-policy.md) says; its § 6 items always): deleting a doc, an ADR or a translated page; changing an ADR's status beyond the missing half of a supersession; adding a breaking change to a released changelog section; renaming a heading other sites link to; anything outside step 3's paths.

## 2. `--user[=<feature|release>]`: help for the product's users

Written for the people who use the product, in their language, never for developers.

- **A feature:** one page per task. The goal in one line; numbered steps with the screen's own labels, read from the UI text and locale files, never invented; what each role can and cannot do; common mistakes, from `/triage-support` how-to cases when there are any.
- **A release** (a tag, or `next` for what is merged and not released): one line per change a user can see, from its cards and PRs. No internal names, file paths or ticket numbers.
- **Checked:** each step names a screen, button or route that exists in the code now. A step that names nothing real is removed, not guessed. With a running dev server, `verify-with-playwright` (frontend pack) walks the steps and takes the pictures.
- **Written to** the project's help folder (`docs/help/` when it has none), one file per page, in every language the product ships. Never `ai/`.

## 3. The drift-log line (default mode)

Every field present:

```
refresh <scope> <date> — drift DEAD=<n> WRONG=<n> UNDOCUMENTED=<n> STALE=<n> · structure <n|0> · runbooks <n|0> · examples <PASS|FAIL step k|N/A|NOT-RUN> · samples <n|N/A|NOT-RUN> · links <r>/<t> · diagram <PASS|n drift|N/A|UNVERIFIED> · docstrings <cov% Δ|N/A|UNVERIFIED> · verdict <PRODUCTION-GRADE|INCOMPLETE>
```

A verdict that contradicts its own counts means the refresh is not finished.

## 4. What another pack owns

Report nothing here that an installed owner grades; use its same-day report when there is one. Without it, name the row and the missing pack.

| Subject | Owner |
|---|---|
| Accepted ADRs and conventions against the code | align `convention-oracle` |
| `.env.example` against the env schema and `.env` | backend `env-diff` |
| The committed spec against the code | backend `http-contract-scan` § 10 |
| Changelog version against the released version | devops `release-integrity-scan` |
| An alert with no `runbook_url` at all | observability `alert-rule-lint` |
| Interface text catalogs | frontend `i18n-scan` |
| `TODO` in code | code-quality `debt-ledger` |
| `ai/**`, `CLAUDE.md`, `AGENTS.md`, `.claude/` | learning `knowledge-ref-scan` |

A class seen in two audits needs a gate, not another audit: `doc-claims.py . --check` in CI, a link checker, a strict site build, a doctest job, each shown to fail once on a planted fault.
