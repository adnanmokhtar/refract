---
description: "Commit gate on the STAGED index — the project's own lint/typecheck/test on staged scope (halt on red), then agent review, secret-scan-method and coverage-gap on every staged file, then a comprehension brief. Refuses the commit on any blocker. Anti-triggers: the whole-branch PR review is `/review-changes` (which also owns the shared reviewer routing table); the no-diff weekly repo pulse is `/check-health`; ranking and fixing at target scale is `/audit`."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /pre-commit

Run right before committing. Scoped to staged diff only — faster than `/check-health`.

## The Premise (read this first, internalize, do not deviate)

**Existing checks are the truth. Mirror project's lint/typecheck/test commands; don't inject new ones.** The repo already declares its quality gates — `package.json` scripts, `Makefile` targets, `pyproject.toml`, `.pre-commit-config.yaml`, `lefthook.yml`, `husky` hooks, the project's `CLAUDE.md` quality section. This command runs THOSE commands on the staged scope. It does NOT introduce a parallel toolchain ("let me try `prettier` even though the project uses `biome`"), does NOT add stricter flags, does NOT reformat with a different style.

**The closure verb is `gate`.** This command never authors files. It returns one of:
- `APPROVED` — mechanical green + agent green.
- `APPROVED_WITH_REQUESTS` — green but non-blocking notes.
- `REQUEST_CHANGES` — at least one blocker; commit refused.

**Forbidden:**
- Asking the user style-flag questions ("tabs or spaces?", "single or double quotes?", "max line length?"). The project's lint config is the answer. Fix to match.
- Inventing a typecheck/lint/test command not declared by the project. If the project has no typecheck script, say so; do not run an ad-hoc `tsc --noEmit` with custom flags.
- Continuing past a red mechanical step to "see what the agents say". Mechanical red poisons the diff context.
- Padding nits to look thorough. Blockers are blockers; nits are nits; nothing in between to inflate the report.

**Mechanical halt — refuse to advance on red:** if `lint` / `typecheck` / `test` returns non-zero on the staged scope, the gate HALTS at Phase 6 mechanical, does NOT dispatch agents, does NOT emit a verdict beyond `REQUEST_CHANGES (mechanical-red)`. Fix the toolchain failure, re-stage, re-run.

**Lightweight default.** Staged scope only. No full-repo passes, no historical commits, no rebuild from clean. If a check needs the full repo (cross-file type errors, transitive test impact), surface that as a Phase 7 note, not as scope creep mid-run.

## Phases applied

VALIDATE type — Phase 6 dominates. Phase 4 = the agent verdict; Phase 5/7 minimal (this command doesn't change files; it gates the commit).

## When to use / NOT to use
- USE: right before `git commit`.
- NOT: nothing staged (command fails fast); replacement for husky/lefthook (different layer — runs IN ADDITION).

## Phase 1 — Understand

- Determine staged scope: `git diff --cached --name-only`.
- If empty → exit `nothing staged`. Don't proceed.
- Success: verdict in {APPROVED, APPROVED_WITH_REQUESTS, REQUEST_CHANGES}; blockers list with file:line + concrete fix.

## Phase 2 — Organize

- Sub-tasks: mechanical pass (lint/typecheck/tests, scoped) THEN agent pass (parallel).
- If mechanical fails: STOP, do not run agents — fix the toolchain failure first.

## Phase 3 — Retrieve

ALWAYS:
- `CLAUDE.md` + `ai/conventions.md` — what reviewers enforce.
- `.claude/rules/*.md` — scoped to changed-path tracks.

PATH-BASED reviewer selection.

**This is a scoped subset of one routing table, not a second table.** The full category→reviewer mapping is `review-changes.md § Phase 6 — Category-based`, and that file is the source of record; two hand-maintained copies drift, and the drift is invisible until something ships through the gap. The rows below are the categories worth paying for on a *staged* diff. For any staged path that matches a category not listed here — `k8s`, `ci`, `iac`, `api-contract`, `events`, `telemetry`, `docker`, `ai-code` — read that row from `review-changes.md` and apply it; do not treat its absence here as "no reviewer needed".

| Touched | Agent + rules to read |
|---|---|
| `apps/**/controllers/`, `services/`, `repositories/` | `api-reviewer` (+ `tenant-isolation-reviewer` if multi-tenant) |
| `app/`, `pages/`, `components/`, `*.vue`, `*.tsx`, `*.jsx`, `*.svelte`, `*.razor`, `*.component.ts` | `ui-reviewer` + `i18n-auditor` |
| DB entities / repositories / raw SQL | `schema-reviewer`, `query-optimizer` |
| DB migrations | `schema-reviewer` (internally invoke `/migration-review`) |
| `__tests__/`, `*.spec.*`, `*.test.*`, test helpers, runner or coverage config | `test-reviewer`, which runs `assertion-strength-scan`, `flake-source-scan`, `test-double-scan` and `suite-execution-scan` by signal on the staged files (testing pack, when installed; the row in `review-changes.md` is the source of record) |
| `auth/`, `crypto/`, `secrets/`, `payment` | `security-auditor` (+ `auth-reviewer` on auth flows) |
| Manifest / lockfile with a **newly added** package (not a version bump) | `security-auditor` + `deps-audit` skill — maintenance health, license, transitive cost, known CVEs, and whether an existing primitive already covers it. An unexplained new dep on a security or data-handling path is a blocker. |

## Phase 4 — Generate (verdict)

- ANY blocker → `REQUEST_CHANGES`, commit BLOCKED.
- Requests-only → `APPROVED_WITH_REQUESTS`, commit allowed; list surfaced.
- Nits-only or clean → `APPROVED`, commit allowed.

## Phase 5 — Update (minimal)

- No persistent file changes — this command gates, it doesn't author.
- If a recurring blocker class emerges (e.g. third commit this week with same pattern), queue to `ai/dynamic/feedback-learned.md`.

## Phase 6 — Validate (the bulk of this command)

### Mechanical (parallel, scoped to staged files)
- **Lint** — only on staged files (most linters support paths).
- **Typecheck** — affected files when toolchain supports it (`tsc --build` with project refs); else full project tsc.
- **Tests** — selective: `vitest related <files>`, `jest --findRelatedTests <files>`, `pytest --picked` (if installed); else suites covering staged paths.

If any mechanical step fails → STOP, do not run agents.

### Agent review (parallel)
- `code-reviewer` on the staged diff.
- Path-selected reviewers (table in Phase 3).
- Each returns: blockers, requests, nits.

### Universal skill checks (every run, regardless of which paths were touched)

A commit is the last moment a secret can be stopped cheaply. After it lands, removal means a rewrite and a rotation. So the two checks that do not depend on file category run here — **earlier** than `/review-changes`, not later:

- **`secret-scan-method` on every staged file.** Not just `auth/` — a key in a test fixture, a seed script, a `.env.example` that stopped being an example, or a config default is the same leak. A real secret in the staged diff is a **blocker**: the commit is refused. If the skill is not installed, run the inline check over the *added* lines: high-entropy strings plus known key prefixes (`AKIA`, `sk-`, `ghp_`, `xoxb-`, `-----BEGIN * PRIVATE KEY-----`, `postgres://…:…@`). Also refuse an accidentally-staged credential FILE (`.env`, `*.pem`, `*.p12`, `id_rsa`, service-account JSON) regardless of content.
- **`coverage-gap` on staged lines.** New behaviour with no covering test is a finding **even when no test file was staged** — otherwise `test-reviewer` never dispatches (its trigger is a staged test path) and the gap is structurally invisible. Severity: request by default; **blocker** on a security / data-integrity / write-path change. Inline fallback when the skill is absent: for each added function / branch / write-path, grep the test tree for the symbol or route; no covering assertion is the finding.

**Code-quality detectors, by signal on the staged lines.** The routing is `review-changes.md` § Code-quality detectors (this pack), by signal on the changed lines — the source of record; apply it to the staged files: `error-handling-scan` (a handler, promise chain, `async` callback, outbound call, lock or busy flag), `type-safety-scan` (a parse, a storage read, a cast or non-null assertion, a checker config), `correctness-smell-scan` (money or date arithmetic, a status switch, a comparator, a loop closure), `suppression-scan` (a new suppression directive or a rule turned off), `duplication-scan` (a bug fix — is the sibling copy fixed too?). Each runs on the staged hunks only; a defect in unstaged or untouched lines is Pre-existing and never blocks the commit. A row they raise is a candidate until refuted (`refute-before-report.md` with `precedents/code-quality.md`). A fired detector that did not run is `UNREVIEWED(<detector>)`, and the gate is incomplete.

**Missing-skill fallback:** never skip either axis. A skipped axis reads as "clean" when it was never checked — note the substitution (`inline:<skill-name>`) in the report.

### Comprehension gate (change-brief)
- Dispatch the `change-brief` skill (mode B — validate; mode A — generate first if the commit body has none) when the staged change matches a trigger tier (> 20 lines, new dependency / public symbol / abstraction, touches I/O / auth / payments, changes an error path / default / permission gate).
- The brief's 5 fields (What / Why this shape / Edge cases / Blast radius / Verified by) must PASS the skill's hand-wave + citation + echo + verification checks. Missing or failing brief = **blocker** — "the code runs" is not "the code is owned".
- Exempt: typo/comment fixes, mechanical renames, formatting, lockfile-only, generated files. Don't manufacture ceremony on trivial diffs.

### Self-audit
- Did every selected reviewer return? Missing reviewer = incomplete gate.
- Partial-stage check (`git add -p` half a file): lint/test scope = staged content; agents read full file from disk including unstaged lines. Note this gap in the report.

## Phase 7 — Improve

- If a blocker pattern repeats across 3+ commits, queue rule sharpening to `ai/dynamic/learned-patterns.md`.
- If an agent verdict was overridden by user, queue feedback to `ai/dynamic/feedback-learned.md` (rule may be too strict).

## Output

```
Pre-commit report  scope=4 staged files

Mechanical:
  PASS  Lint       (4 files, 0 errors)
  PASS  Typecheck  (0 errors)
  PASS  Tests      (12/12 in affected suites)

Universal skills:
  PASS  secret-scan-method   (4 staged files, 0 hits)
  FAIL  coverage-gap  (1 uncovered write-path — see Blockers)
  PASS  error-handling-scan   (signal: 1 new catch; 0 findings)

Review verdict: REQUEST_CHANGES

Blockers (1):
  <modules-root>/orders/orders.service.<ext>:42
    Raw query missing tenant filter — cross-tenant leak risk
    Fix: add tenant scope (the project's tenant-filter primitive) before returning

Requests (2):
  <modules-root>/orders/orders.controller.<ext>:88
    No test for the new error path (404 when product missing)
  <locales-root>/en/orders.json
    Hardcoded copy in OrderList — extract orders.list.empty key

Nits (3): see full report

Commit BLOCKED until blocker resolved.
```

## Failure modes

- Blockers deferred to "next commit" — next commit still ships the blocker.
- **Secret found after the commit landed** — the cheap fix expired at `git commit`; now it is a history rewrite plus a credential rotation. That is why `secret-scan-method` runs here and not only at PR time.
- Nits padded to look thorough — keep blockers as blockers.
- Selective test runs miss transitive regressions on critical paths — run the test level's `stage2` (or «جاهز» / `ready`) before pushing ([`test-level.md`](../../../snippets/test-level.md)); the full suite only on the person's word.
- Husky/lefthook hooks treated as replacement — that layer catches mechanical issues; this layer catches design + security.
- Empty stage with `--allow-empty` style commits — don't proceed.
- Partial-stage gap (`git add -p`): agents see unstaged lines too — note in report.

## Related

### The boundary this command owns

**`/pre-commit` is the only artifact here that gates the STAGED index.** Its scope is `git diff --cached`, its moment is before `git commit`, and its output refuses or permits that commit. Nothing else owns that moment.

**Anti-triggers — route away:**
- *"Review my PR"* → **`/review-changes`**. Same reviewer panel, wider scope (the whole branch diff), later moment, and it ends in a merge verdict rather than a commit gate. Run this one per commit and that one per PR; running this on an already-pushed branch reviews only what happens to be staged, which is usually nothing.
- *"Is the codebase healthy"* → `/check-health` (no diff, weekly cadence).
- *"Rank and fix everything at scale"* → **`/audit`** (global).
- *"Fix what you find"* → this command never authors a file. It gates.
- Nothing staged → exit; do not fall back to reviewing the working tree.

**Deliberate overlap with husky / lefthook / `.pre-commit-config.yaml`:** those run *in addition*, not instead. That layer catches mechanical issues (format, lint, secrets-regex). This layer catches design, security, and comprehension. Neither replaces the other — and this command must run the project's declared hooks' commands rather than a parallel toolchain.

### Sibling commands in code-quality pack
- `/review-changes` — the wider twin and the **source of record for the category→reviewer routing table**. When the two disagree, that file wins.
- `/check-health` — the no-diff periodic pulse.
- `/quality-audit` — the whole-repo code-quality audit (class ledger + verdict) whose detectors this gate runs by signal; `/quality-fix` closes its findings.
- `/simplify` — if the gate's findings are "this is more complicated than it needs to be", that command applies the fix.
- `/find-module` — locate a symbol a blocker cites.

### Rules
- `.claude/rules/engineering-principles.md`
- `.claude/rules/quality-principles.md`
