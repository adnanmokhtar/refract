# Commands cheat sheet

> **Generated file — do not edit by hand.** Regenerate with `python3 scripts/gen-cheatsheet.py`.
> The CI gate `gen-cheatsheet.py --check` turns drift red, so this stays in lock-step with the command files —
> add or change a command and re-run the generator. Full prose lives in [`COMMANDS.md`](COMMANDS.md) + [`REFERENCE.md`](REFERENCE.md).

**235 commands** — core 18 · 24 packs (171) · domains 36 · baseline 10. Every field is derived from the command file (H1 + frontmatter); flags exclude not-supported / script / runner tokens.

Columns: **Command** (with its arg signature shown in the example) · **Summary** (first sentence of the command's description) · **Flags** (`—` = none documented) · **Example**.

## Sections

- [Core commands — global, run anywhere](#core-commands--global-run-anywhere) — 18
- [Pack — ai-engineering](#pack--ai-engineering) — 3
- [Pack — algorithms](#pack--algorithms) — 2
- [Pack — align](#pack--align) — 13
- [Pack — backend](#pack--backend) — 10
- [Pack — business](#pack--business) — 6
- [Pack — code-quality](#pack--code-quality) — 8
- [Pack — data-engineering](#pack--data-engineering) — 5
- [Pack — database](#pack--database) — 5
- [Pack — delivery](#pack--delivery) — 1
- [Pack — devops](#pack--devops) — 7
- [Pack — distributed-systems](#pack--distributed-systems) — 6
- [Pack — documentation](#pack--documentation) — 3
- [Pack — finops](#pack--finops) — 4
- [Pack — frontend](#pack--frontend) — 10
- [Pack — infrastructure](#pack--infrastructure) — 6
- [Pack — learning](#pack--learning) — 8
- [Pack — migration](#pack--migration) — 21
- [Pack — mobile](#pack--mobile) — 6
- [Pack — observability](#pack--observability) — 10
- [Pack — performance](#pack--performance) — 4
- [Pack — product](#pack--product) — 7
- [Pack — security](#pack--security) — 6
- [Pack — testing](#pack--testing) — 8
- [Pack — ui-ux](#pack--ui-ux) — 12
- [Domain commands — materialized when the domain is detected](#domain-commands--materialized-when-the-domain-is-detected) — 36
- [Baseline — universal infra (repo + workspace)](#baseline--universal-infra-repo--workspace) — 10

## Core commands — global, run anywhere

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/align` | Applies a convention the project ALREADY has (token, naming or layer rule, declared helper) in… | `--from-audit`, `--plan`, `--dry-run`, `--status`, `--focus=<list>` | `/align the orders module` |
| `/audit` | Finds everything wrong in existing code across several axes at a target load, ranks it by harm… | `--target-rps=<N>`, `--target-p95=<ms>`, `--plan-only`, `--assess`, `--focus=<list>`, `--strict`, `--skip-p4`, `--max-parallel=<N>`, `--no-boot-check`, `--allow-dirty`, `--status`, `--target-vitals=<spec>`, `--surface=<list>`, `--exclude=<scope>` | `/audit [<scope>] [--target-rps=<N>] [--target-p95=<ms>] [--plan-only \| --assess]` |
| `/delegate` | Hands ONE bounded coding task to a different AI coding CLI, then reviews its diff. | `--to=<cli>`, `--read-only`, `--gate=<cmd>`, `--model=<id>`, `--session=<id>`, `--max-rounds=<N>`, `--files=<globs>`, `--allow-dirty`, `--timeout=<dur>`, `--dry-run`, `--plan` | `/delegate "extract the retry duplication in src/clients/ into one helper" --to=codex --gate="npm test"` |
| `/do` | Routes one plain-language request to the right command and runs it; a small change is built here… | `--route-only` | `/do enhance the sidebar with cleaner padding` |
| `/merge-to` | Merges open PRs into the branch a person names, after checking what they break together: migration… | `--dry-run` | `/merge-to staging — 4 merged · 1 open fix · ready for your word` |
| `/optimize` | Makes finished code simpler and faster across a project or several areas, behaviour unchanged… | `--focus`, `--plan`, `--dry-run`, `--status` | `/optimize the dashboard --focus=performance` |
| `/polish` | Adds the finish a working surface lacks: missing states and hierarchy on screens, one envelope and… | `--direction`, `--focus`, `--plan`, `--dry-run`, `--status` | `/polish the dashboard --direction="cleaner padding, stronger CTA"` |
| `/refactor` | Extracts, renames, flattens, splits or moves ONE named file, module or symbol without changing what… | `--dry-run`, `--plan`, `--status`, `--resume` | `/refactor src/orders/service.ts` |
| `/refine-prompt` | Turns a rough idea or one-liner into a prompt file ready to run, and names the command to run it… | `--interview`, `--no-prompt` | `/refine-prompt "<rough idea>" [--interview] [--no-prompt]` |
| `/review-workflow` | Measures how the work itself went since the last review and mends the way of working: where time… | `--since=<YYYY-MM-DD \| days>`, `--parts=<n>`, `--replay=<card>`, `--list` | `/review-workflow [--since=<YYYY-MM-DD \| days>] [--parts=<n>] [--replay=<card>[,<card>]] [--list]` |
| `/roadmap` | Finds what is intended and not yet built, and plans it in phases; --build builds one phase… | `--goal`, `--build`, `--status`, `--refresh`, `--dry-run`, `--exclude=<areas>`, `--no-table-stakes`, `--allow-dirty`, `--max-parallel=<N>` | `/roadmap [<scope>] [--goal "<intent>"] [--build [<N>]] [--status]` |
| `/scaffold-project` | Makes a new repo that boots from an idea or an ai/ideas brief: ranked stacks to choose from, the… | `--name=<repo>`, `--stack=<key>`, `--no-prompt`, `--dry-run`, `--no-install`, `--no-claude-orchestration` | `/scaffold-project "<idea, or ai/ideas/<YYYYMMDD>-<slug>.md>"` |
| `/setup-project` | Installs or refreshes the Claude layer of a repo (rules, commands, agents, hooks, ai/) in the mode… | `--create`, `--dry-run`, `--yes`, `--include=<pack>`, `--tools=<list>`, `--no-adapters`, `--lightweight`, `--max-subagents=<N>`, `--diff`, `--health`, `--include-runbooks` | `/setup-project ["<intent>"] [flags]` |
| `/setup-project-adapters` | Writes .claude/ out into each enabled AI tool's own format (twelve tools), one way only, so the… | — | `/setup-project-adapters [<tool>...]` |
| `/setup-project-health` | Read-only report on a repo's /setup-project files: age, budgets, drift from the code, dead files… | — | `/setup-project-health` |
| `/task` | Runs ONE tracker card end to end (understand, plan, build, review) and writes its status back. | `--drain`, `--path` | `/task <ref> \| plan <ref> \| refine \| add <source> \| status \| next --drain [--path=full] [test word] [«من غير كومنت»]` |
| `/unify-surfaces` | Puts every table, form, header, tab bar, filter panel, button or validation of an app behind ONE… | `--surfaces=<list>`, `--dry-run`, `--canonical`, `--keep-ad-hoc`, `--status` | `/unify-surfaces --surfaces=tables,filters` |
| `/upgrade-dep` | Moves one dependency, framework or runtime to a named version in any stack, closes the vendor's… | `--all`, `--security`, `--runtime`, `--stay-on-major`, `--ecosystem=<name>`, `--oracle=<command>`, `--no-codemod`, `--no-guide`, `--allow-prerelease`, `--dry-run` | `/upgrade-dep <plugin-a> --dry-run` |

## Pack — ai-engineering

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-ai-feature` | Builds an LLM feature (prompt, extraction, chat, RAG, agent) with its eval set, limits and guards… | `--from-audit=<report: ai/audits/DATE-ai.md>`, `--all` | `/add-ai-feature [<feature>] \| --from-audit=<report: ai/audits/DATE-ai.md> [finding-id ... \| --all]` |
| `/add-eval-set` | Gives a live LLM feature a quality gate: cases, scorers, threshold, baseline and a CI job that can… | `--plan` | `/add-eval-set <feature> [--plan]` |
| `/ai-audit` | Checks the AI parts of a product (model calls, prompts, agents, RAG, evals, token billing) for… | `--plan-only` | `/ai-audit [base-branch] [--plan-only]` |

## Pack — algorithms

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/analyze-complexity` | Use to audit or check algorithms: what breaks, hangs or answers wrong as data grows. | `--diff`, `--classes=<list>`, `--include-cli`, `--plan-only` | `/analyze-complexity [<path>] [--diff[=<base>]] [--classes=<list>] [--include-cli] [--plan-only]` |
| `/design-algorithm` | Designs and ships the right algorithm or data structure for the data's size, with proof and tests. | `--from-audit=<report: ai/audits/DATE-algorithms.md>`, `--all`, `--scale=<spec>`, `--budget=<class>`, `--candidates=<n>`, `--no-tests`, `--plan` | `/design-algorithm "remove repeated scan ids, keep first-seen order, 5M"` |

## Pack — align

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/align-fast` | Use to run one align phase unattended after /align-scan and /align-plan: rows that share no file… | `--max-parallel=<N>`, `--scope=<path>`, `--exclude-tier=<list>`, `--re-audit`, `--dry-run`, `--gate-strict`, `--allow-main` | `/align-fast <N>` |
| `/align-final` | Use when every align phase has passed its gate: checks the whole sweep again end to end and reports… | `--re-audit`, `--re-scan`, `--strict` | `/align-final` |
| `/align-gate` | Use when an align phase is finished and must be allowed to advance: runs the 17 exit checks and… | — | `/align-gate <N>` |
| `/align-park` | Use to set one real but blocked align finding aside with a reason so its phase can pass the gate… | `--blocker=<idiom-missing\\|cross-repo\\|reviewer\\|scope\\|cadence\\|other>`, `--unpark-after=<date\\|event>`, `--no-confirm`, `--override-high` | `/align-park <id> [reason]` |
| `/align-phase` | Use to fix one phase of the align plan row by row, one commit per row, each proved before the next… | `--dry-run`, `--start-from=<id>`, `--stop-on-halt`, `--heavy`, `--max-parallel=<N>`, `--reviewer=<name>`, `--allow-main` | `/align-phase <N>` |
| `/align-plan` | Use after /align-scan to turn the align ledger into phases of at most 12 rows, regressions first… | `--phases=<N>`, `--max-findings-per-phase=<N>`, `--strategy=<class\\|domain\\|mixed>`, `--exclude-class=<list>` | `/align-plan` |
| `/align-promote-tier` | Use when an align row proves larger or smaller than its tier while it is being fixed: changes the… | `--reason` | `/align-promote-tier <finding-id> <trivial\|standard\|heavy> [--reason="<text>"]` |
| `/align-recheck` | Use when asked to align or re-check one area against the project's conventions (\"the sidebar\"… | `--re-detect-only`, `--class=<list>`, `--no-confirm`, `--max-matches=<N>`, `--register-ledger`, `--ledger-only`, `--max-parallel=<N>`, `--allow-dirty` | `/align-recheck <description-or-path> [<more>...]` |
| `/align-replan` | Use when the align plan no longer fits (new findings, a rollback, parked rows that returned, idioms… | `--re-scan-first`, `--include-drifted`, `--include-parked`, `--preserve-verified`, `--phases` | `/align-replan` |
| `/align-rollback` | Use when a finished align phase caused a regression or was the wrong cut: reverts its commits with… | `--dry-run` | `/align-rollback <N>` |
| `/align-scan` | Use when asked to audit, review or check whether code follows the project's own written conventions… | `--changed`, `--scope=<path>`, `--with-owners`, `--first-run`, `--max-subagents=<N>`, `--online` | `/align-scan [--changed <base>] [--scope=<path>] [--with-owners] [--first-run] [--max-subagents=<N>] [--online]` |
| `/align-status` | Use to see where an align sweep stands: progress per phase, halted and parked rows with their age… | `--phase=<N>`, `--stalled`, `--blockers`, `--summary`, `--json` | `/align-status` |
| `/align-unpark` | Use when the blocker of a parked align finding has cleared: puts the row back in the exact status… | `--list-unrevivable` | `/align-unpark <id> [reason]` |

## Pack — backend

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-endpoint` | Adds a route, endpoint, webhook receiver or queue handler to a module that exists: code, tests… | — | `/add-endpoint <module> <METHOD> <path> [purpose]` |
| `/add-feature` | Backend lane preset of the delivery /add-feature: hands it the ask with --lane=backend. | `--lane` | `/add-feature --lane=backend <the ask, verbatim, with every flag the user passed>` |
| `/add-module` | Creates a new backend module or resource with its own table: entity, use cases, repository, routes… | `--plan` | `/add-module <name> [--plan]` |
| `/analyze-module` | One report on one backend module before extending, refactoring or taking it over: correctness… | — | `/analyze-module <path \| name>` |
| `/backend-audit` | Audits a backend, API or service, whole or one module, before release or handover: validation… | `--whole-repo`, `--classes=<validation\|edge\|http\|wire\|jobs\|transitions>`, `--live=<base-url>`, `--spec=<path>` | `/backend-audit [base-branch \| module dir] [--whole-repo] [--classes=<validation\|edge\|http\|wire\|jobs\|transitions>] [--live=<base-url>] [--spec=<path>]` |
| `/backend-fix` | Closes the findings of a /backend-audit report one at a time: a failing test through the real app… | `--all`, `--live=<base-url>` | `/backend-fix [audit-report-path \| finding-id … \| --all] [--live=<base-url>]` |
| `/endpoint-test` | Calls one route on the running local server and compares status and body with what the code… | — | `/endpoint-test [METHOD /path \| controller]` |
| `/fix-bug` | Fixes something broken, crashing, regressed or giving a wrong result: the root cause, a failing… | `--plan`, `--fast`, `--resume=<run-id>` | `/fix-bug <what is wrong> [--plan \| --fast \| --resume=<run-id>] [test word]` |
| `/refactor` | Refactors, splits, renames or cleans up backend code without changing what it does: routes, fields… | — | `/refactor [<scope>]` |
| `/trace-flow` | Follows one request, event or job through the code from entry to database, outside calls and… | — | `/trace-flow <METHOD path \| event \| job \| function>` |

## Pack — business

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/analyze-task` | Turns a rough business idea into studied user stories and a spec: what exists today, every place it… | `--to-board`, `--resume`, `--decisions` | `/analyze-task "<idea>" [--to-board] [--resume <spec>] [--decisions <plan>]` |
| `/audit-business` | Use when asked for a business audit, or to check money, tax, books, payouts, reports, statuses or… | `--whole-repo`, `--classes=<MP,PR,BL,TX,IV,LG,FR,DM,RP,BT,LC,CY>`, `--live=<url>` | `/audit-business [<feature>] [--whole-repo] [--classes=<MP,PR,BL,TX,IV,LG,FR,DM,RP,BT,LC,CY>] [--live=<url>]` |
| `/business-fix` | Closes /audit-business findings, each with a proof that failed first. | `--all` | `/business-fix [audit-report-path \| finding-id ... \| --all]` |
| `/expand-task` | Turns one line (\"make the list faster\") into a task somebody can build from: context, criteria… | `--to-board` | `/expand-task "<brief>" [--to-board]` |
| `/suggest-features` | Use when asked what to build next or what a product like this is missing. | — | `/suggest-features [<scope>]` |
| `/suggest-metrics` | Recommends the few numbers a dashboard should show, each tied to a decision, a formula and a source. | `--funnel=<flow>` | `/suggest-metrics [<scope>] [--funnel=<flow>]` |

## Pack — code-quality

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/check-health` | Weekly or milestone pulse of the whole repo, with no diff: the project's checks must be green, then… | — | `/check-health` |
| `/find-module` | Finds where a module, feature or concept lives in the codebase, with its related files, tests and… | — | `/find-module <name\|concept>` |
| `/pre-commit` | Says whether the STAGED files may be committed: the project's own lint, type check and tests (stops… | — | `/pre-commit` |
| `/quality-audit` | Finds everything wrong in code before a release or handover: hidden failures, wrong logic, money… | `--whole-repo` | `/quality-audit [base-branch] [--whole-repo]` |
| `/quality-fix` | Fixes the findings of a /quality-audit report, or one by id: a failing test first for wrong… | `--all` | `/quality-fix [audit-report-path \| finding-id ... \| --all]` |
| `/refactor` | Restructures one named target without changing behaviour, any stack, with the refactoring-sweep… | — | `/refactor [<scope>]` |
| `/review-changes` | Says whether a PENDING DIFF may merge (APPROVE / REQUEST_CHANGES / BLOCK): runs its tests, sends… | `--full` | `/review-changes [<base>] [--full]` |
| `/simplify` | Makes CHANGED code smaller without changing what it does: removes, inlines, reuses an existing… | — | `/simplify [path]` |

## Pack — data-engineering

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-data-model` | Adds a warehouse or dbt model (staging, intermediate, fact, dimension): grain first, in the style… | `--layer`, `--grain` | `/add-data-model <model-name> [--layer staging\|intermediate\|mart] [--grain "<one sentence>"]` |
| `/audit-data-model` | Counts whether warehouse numbers are right: what one row is, joins that inflate, history, metrics… | `--layer` | `/audit-data-model [<scope>] [--layer mart\|intermediate\|staging]` |
| `/audit-data-quality` | Audits data pipelines (Airflow or Dagster DAGs, dbt, CDC connectors), warehouse models, rollups… | `--whole-repo`, `--classes` | `/audit-data-quality [base-branch] [--whole-repo] [--classes=IN,OR,…]` |
| `/backfill-plan` | Plans a backfill, reprocess or restatement of a warehouse table: limits, a side table, cost, checks… | `--from`, `--to`, `--reason` | `/backfill-plan <model> [--from <date>] [--to <date>] [--reason "<why>"]` |
| `/data-fix` | Fixes the findings of a data audit, or writes the data tests it says are missing, one at a time: a… | `--all`, `--write-tests` | `/data-fix [report-path \| finding-id ... \| --all] [--write-tests]` |

## Pack — database

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-migration` | Writes a reversible migration, online on this engine and version, split into steps when the running… | `--plan` | `/add-migration` |
| `/db-audit` | Audits a database read-only (schema, migrations, queries, transactions, connections) before release… | `--live` | `/db-audit [base-branch] [--live <dev\|staging>]` |
| `/db-fix` | Closes the findings of a /db-audit report, or one confirmed database fault, one at a time: a… | `--all` | `/db-fix [audit-report-path \| finding-id ... \| --all]` |
| `/migration-review` | Reviews one migration, or a branch's migrations, before merge or deploy: each statement's lock… | — | `/migration-review [file\|recent]` |
| `/optimize-query` | Makes one slow query, or the endpoint that runs it, faster: measures it, names the costly plan… | `--plan` | `/optimize-query <endpoint\|sql>` |

## Pack — delivery

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-feature` | Builds a feature in any stack from one page: understand, plan, test first, code, one review, by… | `--lane=<lane>`, `--yes`, `--plan`, `--test=<level>`, `--path`, `--tier`, `--reason`, `--resume=<run-id>` | `/add-feature <description \| specs/<file> \| Spec-ID> [--lane=<lane>[,<lane>]] [--yes] [--plan] [--test=<level>] [--path=full] [--tier=T<n> --reason="…"] [--resume=<run-id>]` |

## Pack — devops

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-ci` | Generate or update a CI workflow for the detected platform and stack. | `--no-security` | `/add-ci [platform] [--no-security]` |
| `/deploy-stage` | Deploys the current branch to staging: checks the tree and CI, deploys, watches health, rehearses… | `--branch=<name>` | `/deploy-stage --branch=feature/refund-button` |
| `/devops-audit` | Checks how a project is built, shipped and run (CI, Dockerfiles, compose, deploy scripts, releases… | `--whole-repo`, `--classes=<family,…>`, `--contexts=<a,b>`, `--settings`, `--settings-dir=<dir>`, `--sandbox=<owner/repo>` | `/devops-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--contexts=<a,b>] [--settings \| --settings-dir=<dir>] [--sandbox=<owner/repo>]` |
| `/devops-fix` | Close /devops-audit findings failing-first, diff-guarded. | `--all`, `--sandbox=<owner/repo>` | `/devops-fix [audit-report-path \| finding-id ... \| --all] [--sandbox=<owner/repo>]` |
| `/dockerize` | Generate a production-ready Dockerfile, .dockerignore, and optional compose for local dev. | — | `/dockerize` |
| `/release` | Production progressive release (canary, blue-green, flag ramp) of a READY run, plan by default, H3… | `--execute`, `--run=<run-id>`, `--strategy`, `--steps`, `--hold`, `--resume` | `/release --strategy=canary\|blue-green\|flag-ramp\|rolling` |
| `/rollback-deploy` | Rolls an environment back to its last healthy deploy: decides whether going back is right, proves… | `--to=<version>`, `--env`, `--dry-run`, `--force` | `/rollback-deploy --env=staging` |

## Pack — distributed-systems

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-event-handler` | Adds a handler for one event from a queue or topic: its effect once whatever the broker does… | — | `/add-event-handler` |
| `/add-saga` | Builds a business action that crosses several services and must end done or undone: steps, undos… | — | `/add-saga` |
| `/audit-distributed-tx` | Counts what a running system shows on the live sources the user names: stuck sagas, dead-letter… | `--live=<source=target,…>` | `/audit-distributed-tx --live=<source=target,…>` |
| `/design-system` | Designs a feature that crosses services, adds a data store or moves who owns data: the sums, a… | — | `/design-system <feature>` |
| `/ds-audit` | Audits queues, workers, consumers, events, outbox, retries, locks, cron, sagas and workflows before… | `--whole-repo`, `--classes=<family,…>`, `--contract-base=<dir>`, `--live=<source=target,…>`, `--runtime` | `/ds-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--contract-base=<dir>] [--live=<source=target,…>] [--runtime]` |
| `/ds-fix` | Closes the findings of /ds-audit in queues, outbox, retries, locks, workflows, sagas or events… | `--all` | `/ds-fix [audit-report-path \| finding-id ... \| --all]` |

## Pack — documentation

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-adr` | Writes a new architecture decision record (ADR) where the project keeps them, in its own form and… | — | `/add-adr [title]` |
| `/add-runbook` | Writes an operational runbook (incident, deploy, rollback, migration, on-call) beside the project's… | `--type=<incident\|deploy\|rollback\|migration\|cutover\|on-call>`, `--related-adr=<NNN>`, `--related-feature=<id>` | `/add-runbook <name> [<description>] [--type=<incident\|deploy\|rollback\|migration\|cutover\|on-call>] [--related-adr=<NNN>] [--related-feature=<id>]` |
| `/doc-refresh` | Audits documentation against the code (--audit, read-only: README, setup, guides, runbooks, ADRs… | `--audit`, `--whole-repo`, `--from-audit=<report>`, `--user`, `--classes=<family,…>`, `--network`, `--no-exec` | `/doc-refresh [base] [--audit] [--whole-repo] [--from-audit=<report>] [--user[=<feature\|release>]] [--classes=<family,…>] [--network] [--no-exec]` |

## Pack — finops

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-cost-attribution` | Says who owns the cloud spend and how much of the bill has no tag or team: keys missing in code… | `--period`, `--export=<FOCUS or CUR path>` | `/audit-cost-attribution [--period <billing-period>] [--export=<FOCUS or CUR path>]` |
| `/cost-guardrails` | Fixes the findings of a cost review, or sets up budgets, spend alerts, quotas and expiry rules, one… | `--from-audit`, `--all`, `--scope` | `/cost-guardrails [--from-audit <report> \| finding-id ... \| --all] [--scope <account\|project\|service\|env>]` |
| `/cost-model` | Works out what one customer, order or request costs to serve, before pricing or a budget: a cost… | `--refresh`, `--export=<FOCUS or CUR path>` | `/cost-model [<unit>] [--refresh] [--export=<FOCUS or CUR path>]` |
| `/cost-review` | Audits what a repository will cost, read-only, and why a cloud, SMS or AI bill could run away… | `--whole-repo`, `--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>`, `--export=<path>`, `--flow-logs=<path>` | `/cost-review [base-branch] [--whole-repo] [--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>] [--export=<path>] [--flow-logs=<path>]` |

## Pack — frontend

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/a11y-audit` | WCAG 2.2 AA audit: preset of /frontend-audit --classes=a11y. | `--whole-repo`, `--routes=<glob>` | `/a11y-audit [base-branch] [--whole-repo] [--routes=<glob>]` |
| `/add-component` | Adds one shared component in the shape its siblings have: typed props, test, story when the project… | — | `/add-component <name>` |
| `/add-crud-page` | Adds the list, create, edit and delete pages of one entity in the shape its siblings have, after… | — | `/add-crud-page <entity>` |
| `/add-feature` | Frontend lane preset of the delivery /add-feature — hands it the ask with --lane=frontend. | `--lane` | `/add-feature --lane=frontend <the ask, verbatim, with every flag the user passed>` |
| `/add-page` | Adds one page or route in the shape its siblings have: view, data, states, permission, text in… | — | `/add-page <route>` |
| `/frontend-audit` | Audits a web front end, a storefront, a page or its components read-only, for example before… | `--whole-repo`, `--classes=<family,...>`, `--routes=<glob>` | `/frontend-audit [base-branch] [--whole-repo] [--classes=<family,...>] [--routes=<glob>]` |
| `/frontend-fix` | Fixes the findings of a frontend, accessibility, i18n or design audit one at a time: a check that… | `--all` | `/frontend-fix [audit-report-path \| finding-id ... \| --all]` |
| `/i18n-audit` | i18n audit: preset of /frontend-audit --classes=i18n. | `--whole-repo`, `--routes=<glob>` | `/i18n-audit [base-branch] [--whole-repo] [--routes=<glob>]` |
| `/refactor` | Restructures frontend code without changing what is drawn, the props contract or which side (server… | — | `/refactor [<scope>]` |
| `/setup-storybook` | Installs Storybook with its MCP addon and a story for every shared component; where Storybook… | — | `/setup-storybook [app-dir]` |

## Pack — infrastructure

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-iam` | Audits who can do what in a cloud account: admin grants, unused permissions, trust policies… | — | `/audit-iam` |
| `/cost-audit` | Finds what to cut from a live cloud bill: idle, oversized or forgotten resources, each by id, with… | — | `/cost-audit` |
| `/infra-audit` | Audits infrastructure files before a launch or an upgrade for what takes the system down, loses its… | `--whole-repo`, `--classes=<family,…>`, `--env=<overlay\|values\|workspace>`, `--plan`, `--kind`, `--live=<context\|profile>` | `/infra-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--env=<overlay\|values\|workspace>] [--plan] [--kind] [--live=<context\|profile>]` |
| `/infra-fix` | Closes the findings of /infra-audit: each shown failing first on a copy, a render or a scratch… | `--all`, `--kind`, `--live=<context\|profile>` | `/infra-fix [audit-report-path \| finding-id ... \| --all] [--kind] [--live=<context\|profile>]` |
| `/k8s-generate` | Writes the Kubernetes manifests or Helm chart for one service, copying the repository's closest… | — | `/k8s-generate <service>` |
| `/provision-tier` | Writes the infrastructure code of a new environment (staging, production, disaster recovery, a… | — | `/provision-tier` |

## Pack — learning

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-knowledge` | Checks what the AI is told (CLAUDE.md, AGENTS.md, rules, ai/, memory, decisions, facts pages)… | `--whole-repo`, `--classes=<refs\|facts\|memory\|decisions\|load\|routed>`, `--memory-dir=<dir>` | `/audit-knowledge [base-branch] [--whole-repo] [--classes=<refs\|facts\|memory\|decisions\|load\|routed>] [--memory-dir=<dir>]` |
| `/detect-drift` | Finds where the code and this project's written conventions no longer agree, says which side to… | — | `/detect-drift [path]` |
| `/eval` | Tests whether the project's written rules and patterns really steer an agent: saved scenarios, a… | `--case`, `--coverage`, `--seed` | `/eval [--case <slug>] [--coverage] [--seed [rules\|conventions\|failures]]` |
| `/learn-from-task` | Writes down what a finished task taught (decisions, patterns, corrections, failed approaches, facts… | — | `/learn-from-task` |
| `/promote-decision` | Turns a VALIDATED entry of ai/dynamic/decisions-pending.md into a numbered ADR in the folder this… | `--list` | `/promote-decision [id]` |
| `/promote-pattern` | Turns a READY entry of ai/dynamic/learned-patterns.md into a written pattern… | — | `/promote-pattern <name>` |
| `/recall` | Searches what this project wrote down in ai/ (lessons, failures, ADRs, patterns, archives) for… | `--kind`, `--owner`, `--since`, `--limit`, `--format` | `/recall <query> [--kind=] [--owner=] [--since=] [--limit=] [--format=]` |
| `/refresh-knowledge` | Makes the AI's knowledge files true again: reads the code anew after a large change and updates… | `--dry-run`, `--from-audit=<report>`, `--all` | `/refresh-knowledge [--dry-run] [--from-audit=<report> \| <finding-id> … \| --all]` |

## Pack — migration

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/compare-v1` | Use when asked to audit or check a port against V1 before a cutover, or whether V2 still does what… | `--whole-repo`, `--v1=<path>`, `--v2=<path>`, `--v1-inventory=<dir>`, `--mig=<dir>`, `--pin=<sha>`, `--live-v1`, `--classes=<surface,semantics,effects,data,cutover,proof,ui>`, `--runs=<dir>`, `--out=<file>` | `/compare-v1 [<feature> \| --whole-repo] [--v1=<path>] [--v2=<path>] [--v1-inventory=<dir>] [--mig=<dir>] [--pin=<sha>] [--live-v1] [--classes=<surface,semantics,effects,data,cutover,proof,ui>] [--runs=<dir>] [--out=<file>]` |
| `/cross-repo-task` | Track what another repo must ship before a migration row can go on: register the need with its… | — | `/cross-repo-task <register \| list \| update \| close \| reopen \| drain>` |
| `/draft-phase-adrs` | After /migration-phase <N> --audit-only: put every place V2 departs from V1 to the user once, and… | `--exclude-features=<ids>`, `--include-cross-cutting` | `/draft-phase-adrs <N> [--exclude-features=<ids>] [--include-cross-cutting]` |
| `/find-and-fix` | Port one V1 feature, or close the gaps on one ledger row: compare V1 and V2, fix V2, compare again… | `--from-audit=<report>` | `/find-and-fix <feature> \| --from-audit=<report> [finding-id …]` |
| `/migrate` | Port V1 to V2 with one command, the whole project or one area: scan both, compare, port, prove, one… | `--plan`, `--max-parallel=<N>`, `--dry-run`, `--re-detect-fields`, `--status`, `--resume`, `--refresh`, `--restart`, `--re-audit`, `--ignore-ledger` | `/migrate [<scope>]` |
| `/migration-deprecate` | Record that a V1 feature will never be ported. | `--adr=<NNNN>`, `--reason`, `--tenant-impact=<low\|medium\|high>`, `--symbol=<name>` | `/migration-deprecate <feature-id> --adr=<NNNN> --reason="<text>" [--tenant-impact=<low\|medium\|high>] [--symbol=<name> …]` |
| `/migration-fast` | Port every row of one migration phase in parallel, in dependency order, unattended: audits, ports… | `--feature=<id>`, `--max-parallel=<N>`, `--re-audit`, `--strict-clean`, `--no-gate` | `/migration-fast <N> complete:` |
| `/migration-final` | Last check of the whole migration: every feature done or an accepted break, every phase passed… | `--re-audit`, `--no-retirement` | `/migration-final [--re-audit] [--no-retirement]` |
| `/migration-gate` | Decide whether migration phase N may close: runs the validator, reads the ledger and audits… | — | `/migration-gate <N>` |
| `/migration-park` | Set one migration feature aside with a reason so it does not block its phase gate… | `--reason`, `--blocker=<type>` | `/migration-park <feature-id> --reason="<text>" [--blocker=<type>]` |
| `/migration-phase` | Run one phase of the migration plan step by step: audit each feature against V1, port what is… | `--audit-only`, `--chain`, `--heavy`, `--feature=<id>` | `/migration-phase <N> [--audit-only \| --chain [--heavy]] [--feature=<id>]` |
| `/migration-plan` | Group the scanned V1 features into phases by dependency and domain and write ai/migration/plan.md… | `--phases=<N>`, `--max-features-per-phase=<N>`, `--max-parallel=<N>` | `/migration-plan [--phases=<N>] [--max-features-per-phase=<N>] [--max-parallel=<N>]` |
| `/migration-promote-tier` | Change the tier (trivial, standard, heavy) of a migration row while it is being ported, and make… | `--reason` | `/migration-promote-tier <feature-id> <trivial\|standard\|heavy> [--reason="<text>"]` |
| `/migration-recheck` | Check one area of V2 against V1 now and fix what differs, named in plain words (\"the sidebar\"… | `--phase=<N>`, `--re-detect-only`, `--no-confirm`, `--max-matches=<N>`, `--match-on`, `--register-ledger`, `--v1-commit=<sha>`, `--max-parallel=<N>` | `/migration-recheck <description or path …> \| --phase=<N>` |
| `/migration-replan` | Rewrite the migration plan from today's ledger when it no longer fits: new or dropped V1 features… | `--reason`, `--re-scan-first`, `--include-drifted`, `--phases=<N>`, `--preserve-passed` | `/migration-replan --reason="<text>" [--re-scan-first] [--include-drifted] [--phases=<N>] [--preserve-passed]` |
| `/migration-rollback` | Undo one migration phase in the repo: ledger rows, audits and ported code go back to the snapshot… | `--reason`, `--dry-run`, `--snapshot=<dir>`, `--keep-audits`, `--cascade-ack=<ids>` | `/migration-rollback <N> --reason="<text>" [--dry-run] [--snapshot=<dir>] [--keep-audits] [--cascade-ack=<ids>]` |
| `/migration-scan` | List every V1 feature at a pinned commit and map it to V2 or <unmapped>: routes, screens down to… | `--scope`, `--pin=<sha>`, `--since=<commit>`, `--include-deferred`, `--include-dead`, `--external-consumer=<ids>`, `--record-v1-inventory`, `--workspace`, `--max-subagents=<N>` | `/migration-scan` |
| `/migration-status` | Show where the V1 to V2 migration stands: counts per status, stalled and blocked rows, parked ones… | `--json` | `/migration-status [--json]` |
| `/migration-sync` | Bring V2 up to date with what V1 merged since last time: pull V1, say what each new commit changes… | `--since=<sha>`, `--analyze-only`, `--plan`, `--dry-run`, `--bootstrap`, `--no-pull`, `--v1-branch`, `--re-audit-touched` | `/migration-sync [<scope>]` |
| `/migration-unpark` | Bring a parked migration feature back with the status and phase it had, once its blocker is gone. | `--reason` | `/migration-unpark <feature-id> --reason="<what changed>"` |
| `/port-feature` | Port one V1 feature with the full chain: contract, plan, code, parity tests, audit, staged cutover. | `--heavy`, `--advance`, `--resume`, `--plan`, `--no-prompt`, `--depend-on-v1`, `--merge-existing`, `--override-paths`, `--unattended` | `/port-feature <feature> [--heavy] [--advance] [--resume]` |

## Pack — mobile

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-feature` | Mobile lane preset of the delivery /add-feature: hands it the ask with --lane=mobile, for a screen… | `--lane` | `/add-feature --lane=mobile <the ask, verbatim, with every flag the user passed>` |
| `/add-screen` | Adds ONE mobile screen to an existing flow, tab or modal stack, copied from the closest sibling… | — | `/add-screen` |
| `/mobile-audit` | Checks a mobile app (React Native, Expo, Flutter, Android, iOS) before a release or handover: what… | `--whole-repo`, `--classes=<family,…>`, `--device=<name>`, `--profile` | `/mobile-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--device=<name>] [--profile=L1\|L2]` |
| `/mobile-fix` | Closes the findings of /mobile-audit one at a time: each is shown failing on a device first, fixed… | `--all`, `--device=<name>` | `/mobile-fix [audit-report-path \| finding-id ... \| --all] [--device=<name>]` |
| `/optimize-bundle` | Makes a mobile app smaller to download: measures the release build, finds the heaviest code, native… | — | `/optimize-bundle` |
| `/refactor` | Refactors, splits, renames or cleans up mobile code without changing what it does: routes, deep… | — | `/refactor [<scope>]` |

## Pack — observability

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-metrics` | Adds counters, histograms or gauges to a service: rate, errors, duration and saturation, with… | — | `/add-metrics` |
| `/add-slo` | Defines one SLO or error budget for a user journey, whole: registry row, spec, generated burn-rate… | `--sli`, `--period` | `/add-slo <service> "<journey>" [--sli=availability\|latency\|freshness\|correctness] [--period=30d]` |
| `/add-telemetry` | Adds logs, metrics, traces, an SLO-linked alert and a runbook to one feature, so its failures can… | — | `/add-telemetry <feature>` |
| `/add-tracing` | Adds distributed tracing or OpenTelemetry to a service, endpoint or job: start-up order, context… | — | `/add-tracing` |
| `/alert-design` | Designs and writes alerts for a service: burn-rate pages, tickets, a heartbeat, a runbook for each… | — | `/alert-design` |
| `/investigate-incident` | Use when asked why production broke, once it is stable: tests at least three competing causes… | `--since=<ISO>`, `--until=<ISO>`, `--bundle=<dir>`, `--run=<run-id>`, `--telemetry=<url>`, `--hypotheses` | `/investigate-incident "<alert or symptom>" [--since=<ISO> --until=<ISO>]` |
| `/obs-audit` | Checks logging, tracing, metrics, alerts, SLOs, dashboards and outside probes before release or… | `--whole-repo`, `--classes=<family,…>`, `--live=<source=url,…>` | `/obs-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--live=<source=url,…>]` |
| `/obs-fix` | Fixes the findings of /obs-audit: logging, tracing, metrics, alert or SLO faults, each proved by a… | `--all`, `--live=<source=url,…>` | `/obs-fix [audit-report-path \| finding-id ... \| --all] [--live=<source=url,…>]` |
| `/postmortem` | Use when asked to write a postmortem or incident review: timeline, causes, and action items that… | `--run=<run-id>`, `--revert=<sha>`, `--incident=<id>`, `--notes=<path>` | `/postmortem --run=<run-id>` |
| `/triage-errors` | Finds what broke in production today from Sentry or another tracker: groups the errors, says what… | `--since`, `--env`, `--yes` | `/triage-errors [--since=24h] [--env=production] [--yes]` |

## Pack — performance

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/bundle-perf` | Finds why a web page is slow: JavaScript per route, largest image, fonts, server rendering, third… | `--changed`, `--plan` | `/bundle-perf [routes \| --changed] [--plan]` |
| `/perf-audit` | Checks a repo, folder or diff for performance and scaling before a release or launch: slow request… | — | `/perf-audit [base-branch \| path \| endpoint]` |
| `/perf-fix` | Closes the findings of a /perf-audit or /bundle-perf report, one or all: a test that fails first… | `--all`, `--plan` | `/perf-fix [audit-report-path \| finding-id ... \| --all] [--plan]` |
| `/profile-perf` | Profiles one slow endpoint, page, job or flow under a realistic load, names the main cause with its… | `--plan` | `/profile-perf <endpoint \| page \| job \| flow> [--plan]` |

## Pack — product

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-requirements` | Reviews a spec or ticket before it is built, or audits what shipped: finished, measurable, ready to… | `--spec`, `--repo`, `--classes`, `--feature=<slug>`, `--live=<url>` | `/audit-requirements [--spec <spec \| ticket \| path>] \| [--repo [--classes=fs,an,en,lr,tr] [--feature=<slug>] [--live=<url>]]` |
| `/define-success` | Fixes how a change will be judged before it ships: one success metric with its baseline, one number… | `--readout` | `/define-success [<change or feature>] \| --readout <slug>` |
| `/frame-problem` | Turns a request or complaint into a problem that can be argued with before anyone builds: who has… | — | `/frame-problem [<problem or feature request>]` |
| `/product-fix` | Closes the findings of /audit-requirements --repo one by one: a test that fails first, a fix at the… | `--all` | `/product-fix [audit-report-path \| finding-id ... \| --all]` |
| `/synthesize-research` | Says what users are telling us, from interviews, tickets, recordings, sales notes, reviews or… | — | `/synthesize-research [<corpus or path>]` |
| `/to-questionnaire` | Writes up to ten questions to send to one person who is not here and on whom a decision waits… | — | `/to-questionnaire [<decision, or path to a brief / interview ledger>]` |
| `/triage-support` | Turns one customer message or ticket into a decision: bug, setting or data, how-to, feature request… | `--yes` | `/triage-support <message \| file> [--yes]` |

## Pack — security

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/dependency-vuln-check` | Reviews all packages before a release or a purchase: known vulnerabilities that really reach this… | — | `/dependency-vuln-check` |
| `/secret-scan` | Finds leaked keys, tokens and passwords in the code and its whole git history, says which are real… | — | `/secret-scan` |
| `/security-audit` | Checks code for security before a release, merge or handover: who can read or change another user's… | `--working-tree`, `--run=<run-id>` | `/security-audit [base-branch] [--working-tree [--run=<run-id>]]` |
| `/security-fix` | Fixes the findings of a security audit or live scan, one at a time: an attack test that fails… | `--all` | `/security-fix [audit-report-path \| finding-id ... \| --all]` |
| `/security-live-scan` | Read-only outside check of a running site or API you own: TLS, headers, exposed files, admin pages… | — | `/security-live-scan will send NON-DESTRUCTIVE requests to ONLY these hosts:` |
| `/threat-model` | Works out what could go wrong with a feature before it is built: login, payments, personal data… | — | `/threat-model <feature>` |

## Pack — testing

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-test` | Adds tests to code that exists, in the style of the repo's own tests, and proves each one fails… | `--review` | `/add-test [target] [--review]` |
| `/flaky-test-hunt` | Runs a suite often enough to see a flaky test, removes its cause everywhere it appears, and closes… | — | `/flaky-test-hunt [pattern]` |
| `/run-tests` | Runs the project's tests with its own runner (what the changed files reach, a path, one feature, or… | `--feature=<id>`, `--all` | `/run-tests <scope>` |
| `/tdd` | Builds a feature or a fix test-first with the tdd-orchestrator agent: one behaviour per cycle, no… | — | `/tdd [feature]` |
| `/test-audit` | Checks a test suite before a release, a rewrite or a handover: tests nothing runs, masked failures… | `--whole-repo` | `/test-audit [base-branch] [--whole-repo]` |
| `/test-fix` | Closes the findings of a test audit one at a time: proves the suite is blind, strengthens the test… | `--all` | `/test-fix [audit-report-path \| finding-id ... \| --all]` |
| `/tester` | Hires expert testers for a round: several people at once use the running product with no script… | `--as=<people>`, `--minutes`, `--fix` | `/tester [<cards \| area \| all>] [--as=<people>] [--minutes=40] [--fix]` |
| `/walk-scenarios` | Walks ONE flow like a tester: writes its cases (wrong state, a late or repeated event, two at once… | `--diff`, `--live`, `--max` | `/walk-scenarios <flow> [--diff [<base>]] [--live <local-url>] [--max=N]` |

## Pack — ui-ux

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-theme-variant` | Adds one theme (dark mode, tenant or brand skin, market variant) beside the existing ones, never… | `--reimagine`, `--plan` | `/add-theme-variant <name>` |
| `/art-direct` | Invents a new look for a product from its goals: three directions, one approval, then builds the… | `--evolve`, `--yes`, `--direction`, `--canvas`, `--reimagine` | `/art-direct <scope>` |
| `/clone-design` | Takes the design system out of a site or screenshot, without its brand, as tokens and reusable… | — | `/clone-design <url-or-image> [<out-dir>]` |
| `/design-first` | Starts the right design command when someone wants to see and approve a design before any code and… | — | `/design-first <scope>` |
| `/design-review` | Audits a screen, form, component or UI change for accessibility, missing states, UX and… | — | `/design-review [path\|screenshot]` |
| `/enhance-ui` | Improves the look of one screen or component with its layout kept: finds where the change belongs… | — | `/enhance-ui the sidebar — complete` |
| `/grab-site` | Mirrors a live website so it looks like the original: its real HTML, CSS, images and fonts, one… | — | `/grab-site <url> [<out-dir>]` |
| `/redesign` | Rebuilds one page, screen or flow whose layout or steps are wrong, in the app's own look: new… | — | `/redesign <description-or-path>` |
| `/ui-audit` | Goes through every page and makes the design better with nobody steering: renders and scores each… | — | `/ui-audit [<scope>]` |
| `/ui-crawl` | Opens every route in a real browser and reports what is broken: errors, failed requests, sideways… | — | `/ui-crawl [<scope>]` |
| `/ui-crawl-fix` | Fixes the mechanical faults a /ui-crawl report repeats across routes (nameless buttons, loose… | — | `/ui-crawl-fix [<class>]` |
| `/ui-sweep` | Measures UI quality across a whole frontend and fixes it in stages: token, component and state… | — | `/ui-sweep [<phase>]` |

## Domain commands — materialized when the domain is detected

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-access-control` _(auth)_ | Audits access control, permissions, roles and IDOR: lists every route with its guard and its owner… | — | `/audit-access-control [path]` |
| `/audit-admin-surface` _(admin)_ | Audits the admin panel, back office, support console or act-as-user feature: who can do what, is… | — | `/audit-admin-surface [path]` |
| `/audit-api-contract` _(public-api)_ | Audits a public, partner or external API before release, a new version or handing out keys: leaking… | — | `/audit-api-contract [<path \| version>]` |
| `/audit-document-pipeline` _(document-generation)_ | Audits how invoices, contracts, statements and other PDF or DOCX files are made: a file that reads… | — | `/audit-document-pipeline [document type or path \| whole repo]` |
| `/audit-experiment` _(ab-testing)_ | Audits an A/B test or its result: do people keep one arm, is exposure counted right, can the winner… | — | `/audit-experiment [experiment id \| path]` |
| `/audit-form-handling` _(forms)_ | Audits forms and what they submit: double orders on a second click, fields a user should not set… | — | `/audit-form-handling [form, route or path \| whole repo]` |
| `/audit-integration` _(integrations)_ | Audits an integration with an outside service (CRM, accounting, calendar, shipping, chat), or why a… | — | `/audit-integration [<vendor or path>]` |
| `/audit-ledger` _(ledger)_ | Audits a wallet, credits, balances, a journal, payouts or transfers, or why balances do not match… | — | `/audit-ledger [<wallet, posting or path>]` |
| `/audit-media-pipeline` _(media-processing)_ | Audits image and video processing (thumbnails, resizing, transcoding, sharp, ffmpeg, ImageMagick)… | — | `/audit-media-pipeline [<pipeline or path>]` |
| `/audit-moderation` _(moderation)_ | Audits content moderation, user reports, bans and trust and safety, for example before posts… | — | `/audit-moderation [<content type or path>]` |
| `/audit-pipeline` _(data-pipeline)_ | Audits a data pipeline, ETL, sync, backfill or warehouse load: doubled or missing rows, a run that… | — | `/audit-pipeline [pipeline or path \| whole repo]` |
| `/audit-scheduling` _(scheduling)_ | Audits bookings, appointments, calendars, availability, recurring events or reminders, or explains… | — | `/audit-scheduling [<path \| feature>]` |
| `/audit-settings` _(settings)_ | Audits settings, preferences, configuration or admin options, or why a change does not take effect… | — | `/audit-settings [<path \| key>]` |
| `/audit-state-machine` _(workflow)_ | Audits statuses, a workflow, approval or order lifecycle, or why something is stuck, moved twice or… | — | `/audit-state-machine [<entity \| path>]` |
| `/audit-streaming-delivery` _(streaming-delivery)_ | Audits video or audio streaming, HLS, DASH, DRM, playback links and encryption keys: who can watch… | — | `/audit-streaming-delivery [<path \| stream>]` |
| `/audit-tracking-plan` _(analytics)_ | Audits analytics, tracking events, a tracking plan or cookie consent: wrong or doubled numbers… | — | `/audit-tracking-plan [path]` |
| `/audit-trail-verify` _(audit-log)_ | Verifies an audit log or activity history: is every sensitive action recorded, can rows be changed… | `--from`, `--to`, `--coverage-only`, `--integrity-only`, `--replica` | `/audit-trail-verify [--from <seq> --to <seq>] [--coverage-only \| --integrity-only] [--replica]` |
| `/compliance-audit` _(compliance)_ | Audits privacy, GDPR and personal data: fields nobody listed, data kept for ever, an export or… | `--full` | `/compliance-audit [module \| whole repo] [--full]` |
| `/dry-run-import` _(import)_ | Checks a data file before it is imported (which rows would fail, doubles, what a repeat does), or… | — | `/dry-run-import [file] [import type or path]` |
| `/flag-audit` _(feature-flags)_ | Audits feature flags: old flags nobody removed, flags with no owner, a flag used as permission… | `--provider=<name>` | `/flag-audit [flag or path \| whole repo] [--provider=<name>]` |
| `/inspect-queue` _(background-jobs)_ | Inspects a queue: is it healthy, why are jobs stuck, late, failing or run twice; or audits… | `--dlq` | `/inspect-queue [queue] [--dlq]` |
| `/probe-cache` _(caching)_ | Audits a cache: one user sees another's data, stale data after a save, a database flooded when an… | — | `/probe-cache [entity, file or key \| whole repo]` |
| `/probe-limits` _(rate-limiting)_ | Tests a rate limit, quota or throttle, or whether sign-in can be hammered: reads how each endpoint… | `--key`, `--count`, `--reset-wait`, `--target` | `/probe-limits <endpoint> [--key <test key>] [--count N] [--reset-wait] [--target <non-production url>]` |
| `/profile-report-query` _(reporting)_ | Profiles or checks a report, dashboard, export or analytics query that is slow, shows a wrong… | — | `/profile-report-query <report name \| path:line>` |
| `/prompt-eval` _(ai)_ | Tests a prompt or model change by running the saved cases through the real builder and real model… | `--case=<id>`, `--runs=<n>` | `/prompt-eval [--case=<id>] [--runs=<n>]` |
| `/replay-charge` _(payment)_ | Tests payment handling by replaying recorded provider events on the local server and reading what… | — | `/replay-charge [<event or fixture>]` |
| `/replay-projection` _(event-sourced)_ | Rebuilds a read model of an event-sourced system from its events when it is wrong, stale, new or… | `--drop`, `--aggregate=<id>`, `--dry-run` | `/replay-projection <view> [--drop \| --shadow] [--aggregate=<id>] [--dry-run]` |
| `/scan-i18n-coverage` _(i18n)_ | Scans translations, languages, Arabic and right-to-left: text left in code, missing keys, wrong… | — | `/scan-i18n-coverage [path or feature \| whole repo]` |
| `/search-audit` _(search)_ | Audits search for another tenant's results, hidden or deleted items, missing or badly ranked hits… | `--index=<name>`, `--query`, `--tenant=<A>`, `--target=<url>`, `--explain` | `/search-audit [--index=<name>] [--query='<text>'] [--tenant=<A>] [--target=<url>] [--explain]` |
| `/simulate-renewal` _(subscriptions)_ | Tests subscription billing by playing a cycle on the local server: renewals, trials, failed… | `--fail`, `--exhaust` | `/simulate-renewal [<fixture>] [--fail] [--exhaust] [-u <local url>]` |
| `/simulate-webhook` _(webhook)_ | Tests or debugs a webhook receiver: replay, a forged or changed message, duplicates, or events that… | `--tamper` | `/simulate-webhook [<fixture>] [--tamper] [-u <non-production url>]` |
| `/tenant-leak-audit` _(multi-tenant)_ | Audits whether one customer can see or change another's data in a shared app, before release or… | — | `/tenant-leak-audit [<module or path>]` |
| `/test-notification` _(notifications)_ | Tests email, SMS, push or WhatsApp by sending one real message per channel to a test recipient and… | `--template=<name>`, `--channel=<email\|sms\|push\|whatsapp>`, `--provider=<name>`, `--to=<test recipient>`, `--debug` | `/test-notification [--template=<name>] [--channel=<email\|sms\|push\|whatsapp>] [--provider=<name>] [--to=<test recipient>] [--debug]` |
| `/test-realtime` _(real-time)_ | Tests or debugs WebSockets, live updates, chat, presence or server-sent events: messages missing… | `--auth`, `--fanout`, `--burst`, `--reconnect`, `--negative`, `--target=<url>` | `/test-realtime [--auth] [--fanout] [--burst=1000] [--reconnect] [--negative] [--target=<url>]` |
| `/token-audit` _(ai)_ | Audits AI cost and token use, or why the model bill grows: calls with no cap, endless history… | — | `/token-audit [path]` |
| `/upload-test` _(file-upload)_ | Tests file uploads end to end: does a file arrive, get checked and open again, and are a wrong… | `--file=<path>`, `--size=<n>`, `--type=<mime>`, `--eicar`, `--bomb`, `--target=<url>` | `/upload-test [--file=<path>] [--size=<n>MB] [--type=<mime>] [--eicar] [--bomb] [--target=<url>]` |

## Baseline — universal infra (repo + workspace)

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/catchup` _(repo)_ | Says where this branch stands after a /clear, a break or a dead session: goal, what is done, what… | — | `/catchup [handoff ["<gotcha>"]]` |
| `/cross-repo-task` _(workspace)_ | Build a feature that spans several sibling repos. | — | `/cross-repo-task "<feature>"` |
| `/execute-plan` _(repo)_ | Builds a saved plan file (written by <command> --plan, another tool or a person) exactly as it… | `--latest`, `--plan-id`, `--dry-run`, `--allow-dirty`, `--no-verify` | `/execute-plan <plan-file> \| --latest \| --plan-id <id> [--dry-run] [--allow-dirty] [--no-verify]` |
| `/fix-bug` _(repo)_ | Fixes something broken, crashing, regressed or giving a wrong result, in any stack: the root cause… | `--plan`, `--fast`, `--resume=<run-id>` | `/fix-bug <what is wrong> [--plan \| --fast \| --resume=<run-id>] [test word]` |
| `/migration-doctor` _(workspace)_ | Find what is wrong in the migration ledgers of all sibling repos: failed checks, blocked… | — | `/migration-doctor` |
| `/migration-workspace-status` _(workspace)_ | Show where a migration that spans several sibling repos stands, from each repo's own ledger, and… | `--repo=<name>`, `--phase=<N>`, `--show-deprecated` | `/migration-workspace-status [--repo=<name>] [--phase=<N>] [--show-deprecated]` |
| `/project-map` _(workspace)_ | Print the workspace registry, or find where a concept lives across the sibling repos. | — | `/project-map ["<concept>"]` |
| `/ship` _(repo)_ | Takes the uncommitted work in the tree to a commit, a push and a pull request, asking before each… | `--yes`, `--no-pr`, `--cleanup` | `/ship ["<commit subject>"] [--yes] [--no-pr] [--cleanup]` |
| `/sync-contract` _(workspace)_ | After an API contract change, derive the diff from the producer, find every consumer in the… | — | `/sync-contract [<producer-repo> or <endpoint>]` |
| `/verify-plan` _(repo)_ | Checks that what was built matches a plan a --plan run wrote: outputs, constraints, verification… | `--latest`, `--plan-id` | `/verify-plan <plan-file> \| --latest \| --plan-id <id>` |

---

_Duplicate names (e.g. `/refactor`, `/add-feature`, `/fix-bug`, `/cross-repo-task`, `/learn-from-task`) are pack-specialized variants — each appears under its own section with that pack's flags + summary._

