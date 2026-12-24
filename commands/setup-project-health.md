---
description: "Use for 'is my setup stale', 'check setup health', 'are the conventions still in sync with the code', 'why does /setup-project say there is no work to do'. Read-only report on a repo's /setup-project files: age, budgets, dead files, missing decisions, unconfirmed claims, other tools' copies. Not to fix drift (/setup-project --refresh), and not for product code (/audit)."
compatibility: Read-only by contract. It never writes, not even logs, and makes no network calls. Needs a repo /setup-project has processed. Exit codes are contractual — 0 for ok or warn, 1 for any fail, 2 for usage error.
kind: command
pack: orchestration
version: 1.2.0
related-commands:
  - /setup-project — generate or refresh setup
  - /setup-project-adapters — re-sync tool adapters
  - /learn-from-task — Phase 6 manual entry point
allowed-tools: [Read, Grep, Glob, Bash]
---

# /setup-project-health

Is this repo's setup alive or rotting? Run the twelve checks, print one table, say what to do. `/setup-project --health` is an alias for this.

- **It never writes, not even logs.** A fix is a line under *Recommended actions* for the person to run.
  Refract scripts are run in their read-only mode only (`audit-setup.sh --read-only`; the others `--stdout`): plain, they write reports into the repo.
- **Every status carries its number**: a count, an age, a path, a line. "Looks healthy" is not a result. A check that could not run is `n/a` with
  the reason, never `ok`.
- Same commit, same answer. No `.claude/`: say there is nothing to grade and stop.

Each check gives `ok`, `warn`, `fail` or `n/a`.

## The checks

**1. Digest freshness.** Days since the last commit of `ai/_session-digest.md` and `ai/_convention-cheatsheet.md` (`git log -1 --format=%cs -- <file>`; a
file's own date changes on checkout). Up to 7 `ok`, up to 30 `warn`, over 30 `fail`. `ai/_decision-index.md` lists a different number of decisions than check 2
finds: `fail`.

**2. ADR coverage.** Find where the project keeps decisions; never assume `ai/decisions/` (many use `docs/decisions/`, `docs/adr/`, `adr/`):

```bash
AI=.claude/skills/decision-record-scan/scripts/adr-index.py
[ -f "$AI" ] || AI="$HOME/.claude/templates/packs/learning/skills/decision-record-scan/scripts/adr-index.py"
python3 -I "$AI" . --list    # tab-separated, one row per decision, the path in column 2; writes nothing
```

No script, or exit 2: `n/a (adr-index not available)`, never "0 ADRs". No folder: `n/a`. Report the folder, the count, how many are from the last 90 days. `warn` for:
a second folder that also holds decisions; commits of the last 30 days on source files that say `decided`, `switching to`, `moving away from`, `chose` or
`adopted`, with no new decision in the same days. Read each such commit first: a rename or a bug fix is not a decision.

**3. Convention drift.** For each rule in `ai/conventions.md` that states a fact about the code (a name pattern, a base class, a folder), search the
code. No match, or more files breaking it than following it: `warn`, with both counts. Report "checked N of M rules".

**4. Budget status.** Limits from `templates/phases/phase-6-learn.md` and `audit-setup.sh` C2x and C2u:

| What | Limit | Over it |
|---|---|---|
| `CLAUDE.md` | 200 lines | `fail` |
| `ai/_session-digest.md` | 300 lines | `fail` |
| Other `ai/` files, decisions excepted | 300 lines each | `fail` |
| `ai/` files the setup did not bring (baseline, pack or domain) | 50 | `fail` |
| `.claude/rules/` without `paths:`, together | 12,000 tokens (bytes ÷ 4) | `warn` |

**5. Dead files.** An `ai/` file with no commit in 180 days that `CLAUDE.md`, the conventions and the rules never name: `warn`. Never delete one.

**6. Tool-adapter parity.** Only for the tools in `.claude/codebase-profile.md`, or whose folder exists:

```bash
~/.claude/scripts/audit-adapter-coverage.sh . --stdout
~/.claude/scripts/apply-adapter-sync.sh .                # no --apply: it only lists
```

Anything missing, against [`setup-project-adapters.md`](setup-project-adapters.md) § Per-adapter minimum output: `fail`. `REFRESH` rows (a tool's copy older than its
source): `warn`, with the count. No other tool: `n/a`.

**7. Idempotency markers.** Each `<!-- setup-project:managed start id=… -->` has its end. One without the other: `fail`. A version newer than
the installed one: `warn`. A managed file with no markers cannot be refreshed safely: `fail`.

**7b. Anchors current.** `~/.claude/scripts/apply-anchors.sh . --check` lists each installed file whose project block is long, names the wrong profile section, or cites a missing file. Any `STALE`: `fail`, with the count and the fix it prints. No profile: `n/a`.

**8. Setup version.** `setup_command:` under `## Setup version` in `.claude/codebase-profile.md`, against `version:` in `~/.claude/commands/setup-project.md`. Different: `warn`, suggest
`/setup-project --upgrade`. No stamp: `n/a`.

**9. Oracle approval and provenance.** `.claude/_extracted-idioms.md` and `.claude/_extracted-codebase.md`, which later runs trust
(`templates/phases/phase-2-profile.md` § Oracle approval). Missing: `n/a`. At most `warn`:

- `approved_by:` empty: no person has reviewed it.
- `approved_hash:` differs from `grep -v '^approved_' <file> | shasum -a 256 | cut -c1-12`: changed since it was approved.
- `[unconfirmed]` or `[UNKNOWN]` claims: list each. `[inferred: …]` claims: the count only.

The person stamps it after reading; this command only prints the lines:

```bash
F=.claude/_extracted-idioms.md
HASH=$(grep -v '^approved_' "$F" | shasum -a 256 | cut -c1-12)
sed -i.bak "s/^approved_by:.*/approved_by: YOUR-NAME@$(date -u +%Y-%m-%dT%H:%MZ)/; s/^approved_hash:.*/approved_hash: $HASH/" "$F" && rm "$F.bak"
```

**10. Plan seam.** `.claude/commands/verify-plan.md` or `execute-plan.md` missing: `fail`. No `.claude/plans/README.md`: `warn`. Then each command that offers `--plan`:
its text must say to write into `.claude/plans/` and stop before building, or the flag does nothing: `fail`. The same in each enabled tool's
copy of it (Gemini tests `{{args}}`; Aider has a "Plan mode" section in `CONVENTIONS.md`).

**11. Product-context provenance.** Seven files state what the code cannot prove: `ai/project-goals.md`, `ai/users-and-personas.md`,
`ai/business-model.md`, `ai/competitive-context.md`, `ai/business-domain.md`, `ai/business-flows.md`, `ai/roadmap.md`. Absent or still the empty template: `n/a`.
Count `[found: <source>]`, `[inferred: <basis>]` and `[unconfirmed]`. At most `warn`: list each `[unconfirmed]`, as questions for the team, and the first few claims
that carry **no** marker. The fix is to mark such a claim `[unconfirmed]`, never to delete it, and never to mark it found from memory.

## The report

First the coverage line ([`coverage-ledger.md`](../templates/snippets/coverage-ledger.md)): checks reviewed, n/a, live but not run, blocked, adding up to 12.

```markdown
# Setup health: <healthy | drifting | stale | broken>

| Check | Status | Detail |
|---|---|---|
| Digest freshness | ok | _session-digest.md committed 2 days ago |
| ADR coverage | warn | docs/decisions: 40 ADRs; 2 commits look like decisions with none |
| Budget | fail | ai/conventions.md = 312 lines (limit 300) |
| Tool-adapter parity | n/a | no other tool enabled |
| Anchors current | fail | 74 STALE |
| … one row per check | | |

## Recommended actions
1. `~/.claude/scripts/apply-anchors.sh . --apply` — 74 files carry an old project block
2. `/add-adr` for <sha>: switched session storage to Redis, or say it was not a decision

Exit: 1
```

- **healthy**: all `ok` or `n/a`. **drifting**: a `warn`, no `fail`. **stale**: a `fail` in 1, 3, 4, 7b or 8. **broken**: a `fail` in 6, 7 or 10. The worst one names the report.
- Order the actions by what misleads an agent most: wrong facts first (7b, 1, 3), then missing files, then size.
- Exit `0` for `ok` and `warn` only, `1` for any `fail`, `2` for a usage error.
