---
description: "Use when asked to audit, assess or harden existing code on several axes at once: architecture, quality, security, database, performance, scale, infrastructure, observability. Asks: 'are we ready for 10x traffic', 'what blocks us at 100K RPS', 'pre-launch hardening sweep', 'senior-engineer assessment' (--assess). Reads freely first, then puts each installed pack's questions, refutes, and lists every fault with its line. One axis alone: /security-audit, /perf-audit, /db-audit, /ai-audit, /design-review. A bare 'pre-launch sweep' is shared with /polish: ask which is meant. Not code quality alone (/optimize), nor features never built (/roadmap)."
compatibility: Works in any stack. Capacity numbers stay estimates unless ai/observability.md declares current load or SLOs.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /audit [<scope>] [--target-rps=<N>] [--target-p95=<ms>] [--plan-only | --assess]

Finds everything wrong in existing code, ranks it by harm at the target load, then fixes it in order.

**Asked in plain words, or through `/do`, to audit, review, check or assess: stop after step 6 and ask before any fix.** `--plan-only`, `--plan`, `--assess`, `--dry-run` and `--status` never edit source. Only a typed `/audit` with none of these goes on to step 7.

## How to run

1. **Scope and target.** Scope: a path, words, or the whole project: code, settings, schema, migrations, CI, containers, infrastructure files; not generated or vendored ones. Count them. Read `CLAUDE.md`, `.claude/_extracted-codebase.md`, `_extracted-idioms.md`, `ai/architecture.md`, `ai/observability.md` and the rules under `ai/`, where present. Target: the flag, else the declared SLO, else twice the measured load, else 100 requests a second at p95 200 ms; say which.
2. **Read every file whole, freely, first.** Before any question or script, write down everything wrong, of any kind, with `path:line`: what would you object to as the person who runs this in production and answers for its data? Follow values from sender to reader.
3. **Then put the questions, for what you did not see**: § The questions here, then the page of each row in § Axes whose signal exists. Open that page in `.claude/commands/` and put its questions to the files you already read; do not start it as a second audit. Its report in `ai/audits/`, newer than the scope's last commit, replaces its questions: take its open rows, checked at their lines. A page not installed: write `not asked: <axis> (<pack> pack not installed)`, never clean.
4. **Refute, never thin out.** Try to break each note: a caller, guard, base class, setting, framework default, or a comment, test, rule or commit saying it is meant ([`refute-before-report.md`](../templates/snippets/refute-before-report.md) § 0). Drop it only when you can quote that. In doubt: `Unconfirmed`, with the check that settles it. A choice nobody recorded is a question for the person. A finding headed for P0 or P1 is judged again by `@verifier`, when installed, given files and claim, not your reasoning.
5. **Rank** by harm at the target × how much it reaches × cost to fix, across all axes, never axis by axis. Reach comes from `.claude/_graph.json` (transitive importers); without it, or older than HEAD, write `blast-radius: estimated`.
6. **Report every finding** (§ Report), then ask once more: what else is wrong that no question named?
7. **Fix**, on a typed `/audit` only: sheet § *Fixing*. No behaviour change unasked, one commit per finding, a new store, cache, queue, breaker or schema change only after the person's pick.

**About 60 files or fewer:** all of it yourself. **More:** split the files, not the axes, by feature, among at most four helpers. Each gets its files, the shared and start-up files, this page and the pages step 3 chose, and does steps 2 to 4. Meanwhile run the scripts of the installed detectors; at the end check only the lines no helper mentioned. Every row a helper returns goes in; join only the same fault in the same place. Read what no helper read.

## Axes

`--focus=<list>` takes these keys; default all.

| `--focus` | Covers | Signal → page to open |
|---|---|---|
| `arch` | axes `01 Architecture`, `22 Modularity / Boundaries` | skill `architectural-diagnosis` |
| `quality` | axes `10 Maintainability`, `03 Correctness` | code → `quality-audit`; tests → `test-audit` |
| `security` | `C1 Security × {every resolved surface}` | always → `security-audit`; model calls → `ai-audit` |
| `db` | `{every concern} × _database` | schema, queries → `db-audit` |
| `perf` | `C2 Performance × {every resolved surface}` | `perf-audit`; heavy computation → `analyze-complexity` |
| `scale` | axes `04 Scalability`, `17 Resilience`, `19 Capacity Planning` + the 13 scale-lens detectors | § Load; queues, events, locks → `ds-audit` |
| `infra` | `{every concern} × _deployment` | infrastructure files → `infra-audit`; CI, images → `devops-audit`; paid services → `cost-review` |
| `obs` | `C3 Observability × {every resolved surface}` | `obs-audit` |

With no `--focus`, also by signal: a server → `backend-audit`; web screens → `frontend-audit`; a native app → `mobile-audit`; money, tax or a status life → `audit-business`; pipelines → `audit-data-quality`; docs → `doc-refresh --audit`; a launch → `audit-requirements --repo`.

How a screen looks needs a render: name `/ui-audit`, never call it clean.

## The questions

**Load: every entry point (route, screen, command, handler, job)**
1. How often × how costly: which is the hottest path at the target?
2. How many calls, queries or fetches does one request cause?
3. Slow outside I/O in the critical path, with no timeout or breaker?
4. One module, pool, process or store everything waits for?
5. A lock or transaction held across I/O? A blocked main thread?
6. A queue, buffer or fan-out with no bound, dead letter or replay?
7. One action, how many writes, renders or messages?
8. Several tenants: can one starve or see the others?
9. Capacity today against the target: pool × replicas, memory, size, quota?
10. Declared SLO against measured?
11. A retry, double click or replay: done twice?
12. State in memory or on local disk that a second instance does not share?
13. Start-up cost × how often it starts?

What each looks like in a web app, mobile, CLI, serverless or pipeline: sheet § *The 13 scale questions by stack*.

**Every I/O call:** what happens on failure: no catch, error unread, no timeout, nobody told? A write path here is always P1.

**Every surface, one variant at a time:** each role, tenant opt-out, plan gate, both arms of a live flag, and each failure path (retry, compensation, rollback, cleanup). Which one lacks the check the others have?

**Every module, even with no fault:** architecture, maintainability, boundaries, domain model, tests, ease of work: good, weak (one cited line), bad. Any bad, or more than two weak: a P3 row, listed as an improvement. Judge from the code's shape, never from a metric.

## Report

```
## /audit: <scope>   target=<…> (<source>)   <n> files read, <n> not
<path:line>  <P0-P4>  <axis>  <what goes wrong, for whom, at what load>. Fix: <in the project's own helper>. Verify: <test or measurement>
Unconfirmed: <path:line>  <axis>  <open link> · <what settles it>
Questions: <a choice nobody recorded>
Improvements: <module>  <weak or bad lens>  <path:line>
Verification: <n> candidates → <n> findings · <n> unconfirmed · <n> refuted
Not asked: <axis or page> <why>
## Actionable next steps
```

- **Every confirmed finding gets its own line**, small ones too, worst first. Never the top few, a count or "and similar"; a repeated fault lists every place. Each line stands alone: name the field or call, the value or moment that breaks it, and the harm; never "same", a bare label or a shortened path.
- **P0**: an incident at the target: corruption, deadlock, exhaustion, unbounded growth. Name the mechanism and the number that triggers it. **P1**: a security gap or wrong result. **P2**: a hot path, with a measured or worked-out gain. **P3**: a structure that causes other findings. **P4**: clean-up.
- No "slow at scale", "etc." or "several places".
- With Write, save the rows in `ai/audit/findings.md` (`findings-check.py ai/audit` exits 0 where installed), the ranked plan in `ai/audit/plan.md`. A plan or assessment opens with the cell ledger: sheet § *Phase 2b*.
- Next steps: the fixing order and one ready command each. Filing leftovers as cards waits for the person's word: `/task add ai/audit/final-report.md`, or `ai/audit/findings.md` when nothing was fixed.

## Flags and rare cases

The sheet is [`audit-full.md`](../templates/snippets/audit-full.md) (in `.claude/templates/snippets/`, else `~/.claude/templates/snippets/`). Open the one section named.

| The call | Read there |
|---|---|
| `--plan-only`, `--plan`, or fixing with a saved plan | *Phase 2b*, *Plan* |
| `--assess` | *Phase 2b*, *Assessment* |
| a typed `/audit` reaching step 7; `--strict` `--skip-p4` `--max-parallel=<N>` `--no-boot-check` `--allow-dirty` | *Fixing* |
| `--status` `--resume` `--reset <id>` `--refresh` `--re-audit` `--restart` `--ignore-ledger` `--surface-blockers` | *A run over several days* |
| `--target-vitals=<spec>` `--target-cold-start=<ms>` `--target-startup=<ms>` `--target-bundle=<bytes>`; a repo of several stacks | *Targets* |
| `--surface=<list>` `--concern=<list>`; a domain's own lens | *Phase 0* |

`--surface`, `--concern` and the ledger are surface-major. A stack name such as `backend-*` MUST NOT be used to gate a matrix cell. No signals recorded: say so. Never silently fall back to the flat 8 buckets.

`--exclude=<scope>` leaves areas out. `--dry-run` shows what would be fixed. `--quiet` is for hooks.
