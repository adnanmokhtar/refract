# Precedents: Documentation (links, paths, setup, env, samples, ADRs, changelogs, translations)

The verifier opens this for a documentation candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Documentation. A match clears the candidate unless the **Flips** evidence is shown with a `file:line` or a run. Numbers
are stable; `doc-claims.py` prints them.

This pack owns docs people read. What agents read (`ai/**`, `CLAUDE.md`, `.claude/**`) is learning's; `.env.example` against the schema, and the OpenAPI file against code,
are backend's; an ADR against code is align's; the changelog version against the release is devops's.

## The claim, restated

> **[doc file:line]** says **[path, script, flag, version, default, endpoint, link]**, while **[the tree, manifest, env schema, router, git history at file:line]** says
> **[another value, or nothing after a written search]**, so the reader **[hits an error / follows a dead link / runs an old command]**.

One end is not a candidate. Which end moves is decided at fix time: about half of real stale references were fixed by restoring the code.

## Scope

1. **Dated records are history** (audits, postmortems, notes, past changelog entries, ADR bodies). Flips: a primary doc links it as current guidance.
2. **Tool folders** (`.claude/`, `.cursor/`) are not project docs. Flips: the README sends readers there.
3. **Paths resolve against the doc's folder, each package root, then a unique suffix** before "missing".
4. **Ignored or generated paths** (`dist/`, `.env`) are not dead. Flips: the doc says committed. 5. **A path a documented command creates** is conditional. Flips: the command is gone.
6. **Placeholders** (`example.com`, `<token>`, `...`). Flips: a step that must run as written. 7. **Routes left out of the spec on purpose:** ask the router.
8. **Env vars the platform or an SDK reads.** Flips: the doc says the app reads it. 9. **CAPS words and framework names** are not env vars or project symbols. Flips: the doc says the project defines it.
10. **Anchors follow the renderer in use** (GitHub, MkDocs, Docusaurus differ). 11. **Translations behind under a banner or policy.** Flips: a different command, code or link.
12. **Versioned docs describe their release.** Flips: served by default. 13. **Superseded ADRs** name removed things. Flips: the status says Accepted. 14. **Excerpts, transcripts, `no_run`** need not compile. Flips: a complete program in a copy-and-run step.
15. **429, 999, 403** are not dead links. Flips: 404, 410 or DNS failure, twice. 16. **The doc is the contract** (spec-first API, public CLI): then the code is wrong. Never edit the doc to bless it.
17. **Generated docs** are fixed at their source. 18. **Versions per package** are not a mismatch. 19. **`kubectl`, cloud and third-party flags** are unverified, not dead. Flips: a manifest here names it otherwise.
20. **A generator's banner** names its own repo. 21. **Steps that need a secret or account** are prerequisites. 22. **Style is a nit** unless an enforced linter says so. 23. **Internal docstrings** are low. Flips: a published package.
24. **Before "undocumented", search** every doc, `--help`, messages and schema text. 25. **An omitted breaking change may be added to an old entry.** 26. **A date is not an ADR id.** 27. **Markdown in test fixtures** is input. 28. **What agents read** is learning's.
29. **A docs gate is proved by failing:** plant a broken link and a broken anchor. 30. **A partial supersession** leaves the old ADR Accepted. Flips: it replaces the whole. 31. **A script that lives in one package** works from there. Flips: the doc runs it from the root.

## Tool traps

32. **Exit codes differ:** lychee 2 is broken links, most others' 2 is a broken tool. Silent passes: `remark` without `--frail`, `oasdiff` without `--fail-on ERR`, TypeDoc warnings, Docusaurus and MkDocs anchors (warn or info), Spectral with no ruleset.
33. **NOT-RUN is never PASS:** pytest exit 5, `--doctest-glob` on plain fences, a missing tool. 34. **Telemetry off** (`REDOCLY_TELEMETRY=off`). Never recommend Optic, Dredd, darglint or jsdoc `check-examples`: dead.

## Do not say

"2,000 misses" (a scope failure) · "the docs job is green" (can it fail?) · "it is only a runbook" (a step that fails at 2 am is HIGH) · "the README is old anyway" (it is the first page read).
