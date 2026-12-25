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
- [Pack — backend](#pack--backend) — 11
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
- [Pack — testing](#pack--testing) — 7
- [Pack — ui-ux](#pack--ui-ux) — 12
- [Domain commands — materialized when the domain is detected](#domain-commands--materialized-when-the-domain-is-detected) — 36
- [Baseline — universal infra (repo + workspace)](#baseline--universal-infra-repo--workspace) — 10

## Core commands — global, run anywhere

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/align` | Use when asked to apply a convention the project ALREADY has, across the project or several areas… | `--from-audit`, `--plan`, `--dry-run`, `--status`, `--focus=<list>` | `/align the orders module` |
| `/audit` | Use when asked to audit, assess or harden existing code on several axes at once: architecture… | `--target-rps=<N>`, `--target-p95=<ms>`, `--plan-only`, `--assess`, `--focus=<list>`, `--strict`, `--skip-p4`, `--max-parallel=<N>`, `--no-boot-check`, `--allow-dirty`, `--status`, `--target-vitals=<spec>`, `--surface=<list>`, `--exclude=<scope>` | `/audit [<scope>] [--target-rps=<N>] [--target-p95=<ms>] [--plan-only \| --assess]` |
| `/delegate` | Hand ONE bounded coding task to a different AI coding CLI, then review its diff. | `--to=<cli>`, `--read-only`, `--gate=<cmd>`, `--model=<id>`, `--session=<id>`, `--max-rounds=<N>`, `--files=<globs>`, `--allow-dirty`, `--timeout=<dur>`, `--dry-run`, `--plan` | `/delegate "extract the retry duplication in src/clients/ into one helper" --to=codex --gate="npm test"` |
| `/do` | Route one natural-language request to the right specialized command, then run it. | `--route-only` | `/do enhance the sidebar with cleaner padding` |
| `/merge-to` | Merge open PRs into the branch a person names, after checking what they break together — migration… | `--dry-run` | `/merge-to staging — 4 merged · 1 open fix · ready for your word` |
| `/optimize` | Use when asked to optimize, clean up or speed up code across a project or several areas - 'optimize… | `--focus`, `--plan`, `--dry-run`, `--status` | `/optimize the dashboard --focus=performance` |
| `/polish` | Use when asked to polish, finish or tidy a surface that works but feels unfinished: 'polish the… | `--direction`, `--focus`, `--plan`, `--dry-run`, `--status` | `/polish the dashboard --direction="cleaner padding, stronger CTA"` |
| `/refactor` | Use when asked to extract, rename, flatten, split or move one named file, module or symbol without… | `--dry-run`, `--plan`, `--status`, `--resume` | `/refactor src/orders/service.ts` |
| `/refine-prompt` | Turn a rough idea, one-liner or ticket into a prompt file that is ready to run, and name the… | `--interview`, `--no-prompt` | `/refine-prompt "<rough idea>" [--interview] [--no-prompt]` |
| `/review-workflow` | Review how the work itself went since the last review, then fix it — where the time goes, what goes… | `--since=<YYYY-MM-DD \| days>`, `--replay=<card>`, `--list` | `/review-workflow [--since=<YYYY-MM-DD \| days>] [--replay=<card>[,<card>]] [--list]` |
| `/roadmap` | Find what is still missing to finish the project, then plan the order to build it. | `--goal`, `--build`, `--status`, `--refresh`, `--dry-run`, `--exclude=<areas>`, `--no-table-stakes`, `--allow-dirty`, `--max-parallel=<N>` | `/roadmap [<scope>] [--goal "<intent>"] [--build [<N>]] [--status]` |
| `/scaffold-project` | Use for 'new project', 'from scratch', 'greenfield', 'build a product from nothing', or an ai/ideas… | `--name=<repo>`, `--stack=<key>`, `--no-prompt`, `--dry-run`, `--no-install`, `--no-claude-orchestration` | `/scaffold-project "<idea, or ai/ideas/<YYYYMMDD>-<slug>.md>"` |
| `/setup-project` | Use to 'set up Claude here', 'analyze this codebase and generate tooling', 'refresh my setup'… | `--create`, `--dry-run`, `--yes`, `--include=<pack>`, `--tools=<list>`, `--no-adapters`, `--lightweight`, `--max-subagents=<N>`, `--diff`, `--health`, `--include-runbooks` | `/setup-project ["<intent>"] [flags]` |
| `/setup-project-adapters` | Use for 'add Cursor / Windsurf / Cline support to this repo', 're-sync the adapters', 'push my rule… | — | `/setup-project-adapters [<tool>...]` |
| `/setup-project-health` | Use for 'is my setup stale', 'check setup health', 'are the conventions still in sync with the… | — | `/setup-project-health` |
| `/task` | Execute ONE tracker item end to end, close it against its requirement list, and write its status… | `--drain`, `--path` | `/task <ref> \| plan <ref> \| refine \| add <source> \| status \| next --drain [--path=full] [test word] [«من غير كومنت»]` |
| `/unify-surfaces` | Use when asked to put every table, form, header, tab bar, filter panel, button or validation in an… | `--surfaces=<list>`, `--dry-run`, `--canonical`, `--keep-ad-hoc`, `--status` | `/unify-surfaces --surfaces=tables,filters` |
| `/upgrade-dep` | Upgrade one dependency, framework or runtime to a named version, any stack, and prove nothing broke. | `--all`, `--security`, `--runtime`, `--stay-on-major`, `--ecosystem=<name>`, `--oracle=<command>`, `--no-codemod`, `--no-guide`, `--allow-prerelease`, `--dry-run` | `/upgrade-dep <plugin-a> --dry-run` |

## Pack — ai-engineering

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-ai-feature` | Use when asked to build an LLM feature (prompt, extraction, chat, RAG, agent) or, with… | `--from-audit=<report: ai/audits/DATE-ai.md>`, `--all` | `/add-ai-feature [<feature>] \| --from-audit=<report: ai/audits/DATE-ai.md> [finding-id ... \| --all]` |
| `/add-eval-set` | Use when a live LLM feature has no evals or a gate that cannot fail: builds the cases, scorers… | `--plan` | `/add-eval-set <feature> [--plan]` |
| `/ai-audit` | Use when asked to audit, review or check the AI parts of a product (model calls, prompts, agents… | `--plan-only` | `/ai-audit [base-branch] [--plan-only]` |

## Pack — algorithms

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/analyze-complexity` | Use when asked to audit, review or check algorithms, or what breaks, hangs or answers wrong as data… | `--diff`, `--classes=<list>`, `--include-cli`, `--plan-only` | `/analyze-complexity [<path>] [--diff[=<base>]] [--classes=<list>] [--include-cli] [--plan-only]` |
| `/design-algorithm` | Use when a problem needs the right algorithm or data structure for its size, or to fix what… | `--from-audit=<report: ai/audits/DATE-algorithms.md>`, `--all`, `--scale=<spec>`, `--budget=<class>`, `--candidates=<n>`, `--no-tests`, `--plan` | `/design-algorithm "remove repeated scan ids, keep first-seen order, 5M"` |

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
| `/add-endpoint` | Use when asked to add a route, endpoint, webhook receiver or queue handler to a module that already… | — | `/add-endpoint <module> <METHOD> <path> [purpose]` |
| `/add-feature` | Backend lane preset of the delivery /add-feature — hands it the ask with --lane=backend. | `--lane` | `/add-feature --lane=backend <the ask, verbatim, with every flag the user passed>` |
| `/add-module` | Use when asked to add, create or scaffold a new backend module or resource with its own table… | `--plan` | `/add-module <name> [--plan]` |
| `/analyze-module` | Use when asked to analyse, review or check one backend module before extending, refactoring or… | — | `/analyze-module <path \| name>` |
| `/backend-audit` | Use when asked to audit, review or check a backend, an API or a service, whole or one module… | `--whole-repo`, `--classes=<validation\|edge\|http\|wire\|jobs\|transitions>`, `--live=<base-url>`, `--spec=<path>` | `/backend-audit [base-branch \| module dir] [--whole-repo] [--classes=<validation\|edge\|http\|wire\|jobs\|transitions>] [--live=<base-url>] [--spec=<path>]` |
| `/backend-fix` | Use when asked to fix, close or repair the findings of a /backend-audit report. | `--all`, `--live=<base-url>` | `/backend-fix [audit-report-path \| finding-id … \| --all] [--live=<base-url>]` |
| `/endpoint-test` | Use when asked to try, call or check a route on the running local server: sends the requests and… | — | `/endpoint-test [METHOD /path \| controller]` |
| `/fix-bug` | Use when something is broken, crashes, regressed or gives a wrong result. | `--plan`, `--fast`, `--resume=<run-id>` | `/fix-bug <what is wrong> [--plan \| --fast \| --resume=<run-id>] [test word]` |
| `/log-tail` | Use when asked to show, follow or filter the logs of the local server, or to find what a failed… | `--since=<time>` | `/log-tail [error \| correlation:<id> \| module:<name> \| tenant:<id>] [--since=<time>]` |
| `/refactor` | Use when asked to refactor, clean up, split or rename backend code without changing what it does… | — | `/refactor [<scope>]` |
| `/trace-flow` | Use when asked how a request, event or job works end to end, or before changing a flow: follows it… | — | `/trace-flow <METHOD path \| event \| job \| function>` |

## Pack — business

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/analyze-task` | Turn a rough business idea into studied user stories and a spec — what exists today, every place it… | `--to-board`, `--resume`, `--decisions` | `/analyze-task "<idea>" [--to-board] [--resume <spec>] [--decisions <plan>]` |
| `/audit-business` | Use when asked for a business audit, or to check orders, payments, refunds, tax, ledger, payouts… | `--whole-repo`, `--classes=<MP,PR,BL,TX,IV,LG,FR,DM,RP,BT,LC,CY>`, `--live=<url>` | `/audit-business [<feature>] [--whole-repo] [--classes=<MP,PR,BL,TX,IV,LG,FR,DM,RP,BT,LC,CY>] [--live=<url>]` |
| `/business-fix` | Close /audit-business findings failing-first; stops on rounding, tax, business-zone and retention… | `--all` | `/business-fix [audit-report-path \| finding-id ... \| --all]` |
| `/expand-task` | Turn a one-line task into a full implementer-ready prompt with context, acceptance criteria, scope… | `--to-board` | `/expand-task "<brief>" [--to-board]` |
| `/suggest-features` | Use when asked what to build next or what a product like this is missing. | — | `/suggest-features [<scope>]` |
| `/suggest-metrics` | Recommend the decision-driving KPIs a dashboard should show, cited and prioritized; --funnel=<flow>… | `--funnel=<flow>` | `/suggest-metrics [<scope>] [--funnel=<flow>]` |

## Pack — code-quality

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/check-health` | Weekly or milestone pulse of the whole repo, with no diff: the project's checks must be green, then… | — | `/check-health` |
| `/find-module` | Find where a module, feature or concept lives in the codebase, with its related files, tests and… | — | `/find-module <name\|concept>` |
| `/pre-commit` | Commit gate on the STAGED files, just before git commit: the project's own lint, type check and… | — | `/pre-commit` |
| `/quality-audit` | Use when asked to audit, review or check code before a release or handover, or to find everything… | `--whole-repo` | `/quality-audit [base-branch] [--whole-repo]` |
| `/quality-fix` | Close the findings of a /quality-audit report, or one by id: wrong behaviour is proved by a failing… | `--all` | `/quality-fix [audit-report-path \| finding-id ... \| --all]` |
| `/refactor` | Restructure one named target without changing behaviour, any stack, with the refactoring-sweep… | — | `/refactor [<scope>]` |
| `/review-changes` | Reviews a PENDING DIFF and ends in a merge verdict (APPROVE / REQUEST_CHANGES / BLOCK) backed by a… | `--full` | `/review-changes [<base>] [--full]` |
| `/simplify` | Make CHANGED code smaller without changing what it does: remove, inline, reuse an existing helper… | — | `/simplify [path]` |

## Pack — data-engineering

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-data-model` | Use when asked to add a warehouse or dbt model (staging, intermediate, fact, dimension): grain… | `--layer`, `--grain` | `/add-data-model <model-name> [--layer staging\|intermediate\|mart] [--grain "<one sentence>"]` |
| `/audit-data-model` | Use when two dashboards disagree, a total looks inflated, or before a mart is shown: checks what… | `--layer` | `/audit-data-model [<scope>] [--layer mart\|intermediate\|staging]` |
| `/audit-data-quality` | Use when asked to audit, review or check pipelines, warehouse models, rollups, exports or data… | `--whole-repo`, `--classes` | `/audit-data-quality [base-branch] [--whole-repo] [--classes=IN,OR,…]` |
| `/backfill-plan` | Use when asked to backfill, reprocess or restate a warehouse table: limits, a side table, cost… | `--from`, `--to`, `--reason` | `/backfill-plan <model> [--from <date>] [--to <date>] [--reason "<why>"]` |
| `/data-fix` | Use when asked to fix the findings of a data audit, or to write the data tests it says are missing. | `--all`, `--write-tests` | `/data-fix [report-path \| finding-id ... \| --all] [--write-tests]` |

## Pack — database

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-migration` | Use when asked to add, change, rename or drop a column, table, index or constraint, or to backfill… | `--plan` | `/add-migration` |
| `/db-audit` | Use when asked to audit, review or check a database, its schema, migrations, queries, transactions… | `--live` | `/db-audit [base-branch] [--live <dev\|staging>]` |
| `/db-fix` | Use when asked to fix or close the findings of a /db-audit report, or one database fault already… | `--all` | `/db-fix [audit-report-path \| finding-id ... \| --all]` |
| `/migration-review` | Use when asked to review or check one migration, or a branch's migrations, before merge or deploy… | — | `/migration-review [file\|recent]` |
| `/optimize-query` | Use when one query, or the endpoint that runs it, is slow and must be made faster. | `--plan` | `/optimize-query <endpoint\|sql>` |

## Pack — delivery

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-feature` | Build a feature in any stack from one page — understand, plan, test first, code, one review, sized… | `--lane=<lane>`, `--yes`, `--plan`, `--test=<level>`, `--path`, `--tier`, `--reason`, `--resume=<run-id>` | `/add-feature <description \| specs/<file> \| Spec-ID> [--lane=<lane>[,<lane>]] [--yes] [--plan] [--test=<level>] [--path=full] [--tier=T<n> --reason="…"] [--resume=<run-id>]` |

## Pack — devops

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-ci` | Generate or update a CI workflow for the detected platform and stack. | `--no-security` | `/add-ci [platform] [--no-security]` |
| `/deploy-stage` | Deploy the current branch to staging. | `--branch=<name>` | `/deploy-stage --branch=feature/refund-button` |
| `/devops-audit` | Use when asked to audit, review or check how a project is built, shipped or run: CI pipelines… | `--whole-repo`, `--classes=<family,…>`, `--contexts=<a,b>`, `--settings`, `--settings-dir=<dir>`, `--sandbox=<owner/repo>` | `/devops-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--contexts=<a,b>] [--settings \| --settings-dir=<dir>] [--sandbox=<owner/repo>]` |
| `/devops-fix` | Close /devops-audit findings failing-first, diff-guarded. | `--all`, `--sandbox=<owner/repo>` | `/devops-fix [audit-report-path \| finding-id ... \| --all] [--sandbox=<owner/repo>]` |
| `/dockerize` | Generate a production-ready Dockerfile, .dockerignore, and optional compose for local dev. | — | `/dockerize` |
| `/release` | Production progressive release (canary, blue-green, flag ramp) of a READY run, plan by default, H3… | `--execute`, `--run=<run-id>`, `--strategy`, `--steps`, `--hold`, `--resume` | `/release --strategy=canary\|blue-green\|flag-ramp\|rolling` |
| `/rollback-deploy` | Roll back an environment to its last healthy deploy. | `--to=<version>`, `--env`, `--dry-run`, `--force` | `/rollback-deploy --env=staging` |

## Pack — distributed-systems

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-event-handler` | Add an event handler. | — | `/add-event-handler` |
| `/add-saga` | Implement a saga (orchestration / choreography) for a multi-step distributed transaction with… | — | `/add-saga` |
| `/audit-distributed-tx` | Runtime lane of /ds-audit: stuck sagas, DLQ depth, compensation gaps, unknown event versions on… | `--live=<source=target,…>` | `/audit-distributed-tx --live=<source=target,…>` |
| `/design-system` | Produce a system design: service boundaries, data ownership, consistency, failure modes, ADRs. | — | `/design-system <feature>` |
| `/ds-audit` | Use when asked to audit, review or check queues, workers, consumers, events, outbox, retries… | `--whole-repo`, `--classes=<family,…>`, `--contract-base=<dir>`, `--live=<source=target,…>`, `--runtime` | `/ds-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--contract-base=<dir>] [--live=<source=target,…>] [--runtime]` |
| `/ds-fix` | Use when asked to fix or close distributed-systems findings from /ds-audit: queue, outbox, retry… | `--all` | `/ds-fix [audit-report-path \| finding-id ... \| --all]` |

## Pack — documentation

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-adr` | Write a new ADR where the project keeps them (docs/adr, docs/decisions, ai/decisions…): sibling… | — | `/add-adr [title]` |
| `/add-runbook` | Author an operational runbook (incident, deploy, rollback, on-call) beside the project's runbooks… | `--type=<incident\|deploy\|rollback\|migration\|cutover\|on-call>`, `--related-adr=<NNN>`, `--related-feature=<id>` | `/add-runbook <name> [<description>] [--type=<incident\|deploy\|rollback\|migration\|cutover\|on-call>] [--related-adr=<NNN>] [--related-feature=<id>]` |
| `/doc-refresh` | Use when asked to audit, review or check documentation (--audit, read-only: README, setup steps… | `--audit`, `--whole-repo`, `--from-audit=<report>`, `--user`, `--classes=<family,…>`, `--network`, `--no-exec` | `/doc-refresh [base] [--audit] [--whole-repo] [--from-audit=<report>] [--user[=<feature\|release>]] [--classes=<family,…>] [--network] [--no-exec]` |

## Pack — finops

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-cost-attribution` | Use when asked who owns the cloud spend, or how much of the bill has no tag or team: keys missing… | `--period`, `--export=<FOCUS or CUR path>` | `/audit-cost-attribution [--period <billing-period>] [--export=<FOCUS or CUR path>]` |
| `/cost-guardrails` | Use when asked to fix the findings of a cost review, or to set up budgets, spend alerts, quotas and… | `--from-audit`, `--all`, `--scope` | `/cost-guardrails [--from-audit <report> \| finding-id ... \| --all] [--scope <account\|project\|service\|env>]` |
| `/cost-model` | Use when asked what one customer, order or request costs to serve, before pricing or a budget: a… | `--refresh`, `--export=<FOCUS or CUR path>` | `/cost-model [<unit>] [--refresh] [--export=<FOCUS or CUR path>]` |
| `/cost-review` | Use when asked to audit, review or check what a repository will cost, or why a cloud, SMS or AI… | `--whole-repo`, `--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>`, `--export=<path>`, `--flow-logs=<path>` | `/cost-review [base-branch] [--whole-repo] [--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>] [--export=<path>] [--flow-logs=<path>]` |

## Pack — frontend

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/a11y-audit` | WCAG 2.2 AA audit: preset of /frontend-audit --classes=a11y. | `--whole-repo`, `--routes=<glob>` | `/a11y-audit [base-branch] [--whole-repo] [--routes=<glob>]` |
| `/add-component` | Scaffold a reusable component with typed props, tests, and (optional) Storybook entry. | — | `/add-component <name>` |
| `/add-crud-page` | Scaffold list + create + edit + delete pages for one entity end-to-end. | — | `/add-crud-page <entity>` |
| `/add-feature` | Frontend lane preset of the delivery /add-feature — hands it the ask with --lane=frontend. | `--lane` | `/add-feature --lane=frontend <the ask, verbatim, with every flag the user passed>` |
| `/add-page` | Scaffold a page/route with view, store slice, service, types, i18n keys, and tests. | — | `/add-page <route>` |
| `/frontend-audit` | Use when asked to audit, review or check a web front end, a storefront, a page or its components… | `--whole-repo`, `--classes=<family,...>`, `--routes=<glob>` | `/frontend-audit [base-branch] [--whole-repo] [--classes=<family,...>] [--routes=<glob>]` |
| `/frontend-fix` | Close /frontend-audit findings, failing-first, fixed at the component. | `--all` | `/frontend-fix [audit-report-path \| finding-id ... \| --all]` |
| `/i18n-audit` | i18n audit: preset of /frontend-audit --classes=i18n. | `--whole-repo`, `--routes=<glob>` | `/i18n-audit [base-branch] [--whole-repo] [--routes=<glob>]` |
| `/refactor` | Frontend-targeted refactor: preserves render output, props contracts, and hydration safety. | — | `/refactor [<scope>]` |
| `/setup-storybook` | Install Storybook with the MCP addon and a story for every shared component; on a repo that already… | — | `/setup-storybook [app-dir]` |

## Pack — infrastructure

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-iam` | Use when asked to audit IAM or who can do what in a cloud account: wide or admin grants, unused… | — | `/audit-iam` |
| `/cost-audit` | Use when asked to cut the cloud bill or find idle, oversized or forgotten resources in a live… | — | `/cost-audit` |
| `/infra-audit` | Use when asked to audit, review or check infrastructure (Terraform, OpenTofu, CloudFormation, CDK… | `--whole-repo`, `--classes=<family,…>`, `--env=<overlay\|values\|workspace>`, `--plan`, `--kind`, `--live=<context\|profile>` | `/infra-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--env=<overlay\|values\|workspace>] [--plan] [--kind] [--live=<context\|profile>]` |
| `/infra-fix` | Use after /infra-audit, to close its findings: each is shown failing first on a copy, a render or a… | `--all`, `--kind`, `--live=<context\|profile>` | `/infra-fix [audit-report-path \| finding-id ... \| --all] [--kind] [--live=<context\|profile>]` |
| `/k8s-generate` | Use to write the Kubernetes manifests or Helm chart for one service (Deployment, Service, Ingress… | — | `/k8s-generate <service>` |
| `/provision-tier` | Use to write the infrastructure code of a new environment (dev, staging, production, disaster… | — | `/provision-tier` |

## Pack — learning

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-knowledge` | Use when asked to audit, review or check what the AI is told (CLAUDE.md, AGENTS.md, rules, ai/… | `--whole-repo`, `--classes=<refs\|facts\|memory\|decisions\|load\|routed>`, `--memory-dir=<dir>` | `/audit-knowledge [base-branch] [--whole-repo] [--classes=<refs\|facts\|memory\|decisions\|load\|routed>] [--memory-dir=<dir>]` |
| `/detect-drift` | Code vs documented conventions: dispatches align's oracle when installed; logs divergences to… | — | `/detect-drift [path]` |
| `/eval` | Score the AI knowledge against saved eval cases; --coverage counts guarded units with… | `--case`, `--coverage`, `--seed` | `/eval [--case <slug>] [--coverage] [--seed [rules\|conventions\|failures]]` |
| `/learn-from-task` | Capture a finished task's decisions, patterns, corrections and failures into the sinks, with… | — | `/learn-from-task` |
| `/promote-decision` | Graduate a VALIDATED entry in decisions-pending.md into a numbered ADR in the project's detected… | — | `/promote-decision [id]` |
| `/promote-pattern` | Graduate a READY entry in learned-patterns.md into a formal ai/patterns/<name>.md (curator draft… | — | `/promote-pattern <name>` |
| `/recall` | Search this project's ai/ memory (sinks, failures, ADRs, patterns, archives) with BM25; returns… | `--kind`, `--owner`, `--since`, `--limit`, `--format` | `/recall <query> [--kind=] [--owner=] [--since=] [--limit=] [--format=]` |
| `/refresh-knowledge` | Re-derive the oracle and profile from source, or close /audit-knowledge findings failing first… | `--dry-run`, `--from-audit=<report>`, `--all` | `/refresh-knowledge [--dry-run] [--from-audit=<report> \| <finding-id> … \| --all]` |

## Pack — migration

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/compare-v1` | Use when asked to audit, review or check a port against V1 before a cutover, or whether V2 still… | `--whole-repo`, `--v1=<path>`, `--v2=<path>`, `--v1-inventory=<dir>`, `--mig=<dir>`, `--pin=<sha>`, `--live-v1`, `--classes=<surface,semantics,effects,data,cutover,proof,ui>`, `--runs=<dir>`, `--out=<file>` | `/compare-v1 [<feature> \| --whole-repo] [--v1=<path>] [--v2=<path>] [--v1-inventory=<dir>] [--mig=<dir>] [--pin=<sha>] [--live-v1] [--classes=<surface,semantics,effects,data,cutover,proof,ui>] [--runs=<dir>] [--out=<file>]` |
| `/cross-repo-task` | Track what another repo must ship before a migration row can go on: register the need with its… | — | `/cross-repo-task <register \| list \| update \| close \| reopen \| drain>` |
| `/draft-phase-adrs` | After /migration-phase <N> --audit-only: put every place V2 departs from V1 to the user once, and… | `--exclude-features=<ids>`, `--include-cross-cutting` | `/draft-phase-adrs <N> [--exclude-features=<ids>] [--include-cross-cutting]` |
| `/find-and-fix` | Port one V1 feature, or close the gaps on one ledger row: compare V1 and V2, fix V2, compare again… | `--from-audit=<report>` | `/find-and-fix <feature> \| --from-audit=<report> [finding-id …]` |
| `/migrate` | Port V1 to V2 with one command, the whole project or one area: scan both, compare, port, prove, one… | `--plan`, `--dry-run`, `--max-parallel=<N>`, `--exclude=<areas>`, `--surface-blockers`, `--re-detect-fields`, `--status`, `--resume`, `--refresh`, `--restart`, `--re-audit`, `--ignore-ledger` | `/migrate [<scope>]` |
| `/migration-deprecate` | Record that a V1 feature will never be ported. | `--adr=<NNNN>`, `--reason`, `--tenant-impact=<low\|medium\|high>`, `--symbol=<name>` | `/migration-deprecate <feature-id> --adr=<NNNN> --reason="<text>" [--tenant-impact=<low\|medium\|high>] [--symbol=<name> …]` |
| `/migration-fast` | Port every row of one migration phase in parallel, in dependency order, unattended: audits, ports… | `--feature=<id>`, `--max-parallel=<N>`, `--re-audit`, `--strict-clean`, `--no-gate` | `/migration-fast <N> complete:` |
| `/migration-final` | Last check of the whole migration: every feature done or an accepted break, every phase passed… | `--re-audit`, `--no-retirement` | `/migration-final [--re-audit] [--no-retirement]` |
| `/migration-gate` | Decide whether migration phase N may close: runs the validator, reads the ledger and audits… | — | `/migration-gate <N>` |
| `/migration-park` | Set one migration feature aside with a reason so it does not block its phase gate… | `--reason`, `--blocker=<type>` | `/migration-park <feature-id> --reason="<text>" [--blocker=<type>]` |
| `/migration-phase` | Run one phase of the migration plan: audit each feature against V1, port what is missing, prove it… | `--audit-only`, `--chain`, `--heavy`, `--feature=<id>` | `/migration-phase <N> [--audit-only \| --chain [--heavy]] [--feature=<id>]` |
| `/migration-plan` | Group the scanned V1 features into phases by dependency and domain and write ai/migration/plan.md. | `--phases=<N>`, `--max-features-per-phase=<N>`, `--max-parallel=<N>` | `/migration-plan [--phases=<N>] [--max-features-per-phase=<N>] [--max-parallel=<N>]` |
| `/migration-promote-tier` | Change the tier (trivial, standard, heavy) of a migration row while it is being ported, and make… | `--reason` | `/migration-promote-tier <feature-id> <trivial\|standard\|heavy> [--reason="<text>"]` |
| `/migration-recheck` | Check one area of V2 against V1 now and fix what differs, named in plain words (\"the sidebar\"… | `--phase=<N>`, `--re-detect-only`, `--no-confirm`, `--max-matches=<N>`, `--match-on`, `--register-ledger`, `--v1-commit=<sha>`, `--max-parallel=<N>` | `/migration-recheck <description or path …> \| --phase=<N>` |
| `/migration-replan` | Rewrite the migration plan from today's ledger when it no longer fits: new or dropped V1 features… | `--reason`, `--re-scan-first`, `--include-drifted`, `--phases=<N>`, `--preserve-passed` | `/migration-replan --reason="<text>" [--re-scan-first] [--include-drifted] [--phases=<N>] [--preserve-passed]` |
| `/migration-rollback` | Undo one migration phase in the repo: ledger rows, audits and ported code go back to the snapshot… | `--reason`, `--dry-run`, `--snapshot=<dir>`, `--keep-audits`, `--cascade-ack=<ids>` | `/migration-rollback <N> --reason="<text>" [--dry-run] [--snapshot=<dir>] [--keep-audits] [--cascade-ack=<ids>]` |
| `/migration-scan` | List every V1 feature at a pinned commit and map it to V2 or <unmapped>: routes, screens down to… | `--scope`, `--pin=<sha>`, `--since=<commit>`, `--include-deferred`, `--include-dead`, `--external-consumer=<ids>`, `--record-v1-inventory`, `--workspace`, `--max-subagents=<N>` | `/migration-scan` |
| `/migration-status` | Show where the V1 to V2 migration stands: counts per status, stalled and blocked rows, parked ones… | `--json` | `/migration-status [--json]` |
| `/migration-sync` | Bring V2 up to date with what V1 merged since last time: pull V1, list its new commits, say what… | `--since=<sha>`, `--analyze-only`, `--plan`, `--dry-run`, `--bootstrap`, `--no-pull`, `--v1-branch`, `--re-audit-touched` | `/migration-sync [<scope>]` |
| `/migration-unpark` | Bring a parked migration feature back with the status and phase it had, once its blocker is gone. | `--reason` | `/migration-unpark <feature-id> --reason="<what changed>"` |
| `/port-feature` | Port one V1 feature with the full chain: contract, plan, code, parity tests, audit, staged cutover. | `--heavy`, `--advance`, `--resume`, `--plan`, `--no-prompt`, `--depend-on-v1`, `--merge-existing`, `--override-paths`, `--unattended` | `/port-feature <feature> [--heavy] [--advance] [--resume]` |

## Pack — mobile

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-feature` | Mobile lane preset of the delivery /add-feature — hands it the ask with --lane=mobile. | `--lane` | `/add-feature --lane=mobile <the ask, verbatim, with every flag the user passed>` |
| `/add-screen` | Use to add ONE mobile screen to an existing flow, tab or modal stack: route, screen, state, links… | — | `/add-screen` |
| `/mobile-audit` | Use when asked to audit, review or check a mobile app (React Native, Expo, Flutter, Android, iOS)… | `--whole-repo`, `--classes=<family,…>`, `--device=<name>`, `--profile` | `/mobile-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--device=<name>] [--profile=L1\|L2]` |
| `/mobile-fix` | Use after /mobile-audit, to close its findings: each is shown failing on a device first, fixed at… | `--all`, `--device=<name>` | `/mobile-fix [audit-report-path \| finding-id ... \| --all] [--device=<name>]` |
| `/optimize-bundle` | Use when a mobile app is too large or starts slowly: measures the release build, finds the heaviest… | — | `/optimize-bundle` |
| `/refactor` | Mobile-targeted refactor — preserves navigation contracts, platform lifecycle, and bundle budgets. | — | `/refactor [<scope>]` |

## Pack — observability

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-metrics` | Use when asked to add metrics, counters, histograms or gauges to a service: rate, errors, duration… | — | `/add-metrics` |
| `/add-slo` | Use when asked to define an SLO or error budget for a journey: registry row, spec, generated… | `--sli`, `--period` | `/add-slo <service> "<journey>" [--sli=availability\|latency\|freshness\|correctness] [--period=30d]` |
| `/add-telemetry` | Use when asked to instrument a feature so its failures can be seen: logs, metrics, traces, an… | — | `/add-telemetry <feature>` |
| `/add-tracing` | Use when asked to add distributed tracing or OpenTelemetry to a service, endpoint or job: start-up… | — | `/add-tracing` |
| `/alert-design` | Use when asked to add or design alerts for a service: burn-rate pages, tickets, a heartbeat, a… | — | `/alert-design` |
| `/investigate-incident` | Use when asked why production broke, once it is stable: tests at least three competing causes… | `--since=<ISO>`, `--until=<ISO>`, `--bundle=<dir>`, `--run=<run-id>`, `--telemetry=<url>`, `--hypotheses` | `/investigate-incident "<alert or symptom>" [--since=<ISO> --until=<ISO>]` |
| `/obs-audit` | Use when asked to audit, review or check logging, tracing, metrics, alerts, SLOs, dashboards or… | `--whole-repo`, `--classes=<family,…>`, `--live=<source=url,…>` | `/obs-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--live=<source=url,…>]` |
| `/obs-fix` | Use when asked to fix or close observability findings from /obs-audit: logging, tracing, metrics… | `--all`, `--live=<source=url,…>` | `/obs-fix [audit-report-path \| finding-id ... \| --all] [--live=<source=url,…>]` |
| `/postmortem` | Use when asked to write a postmortem or incident review: timeline, causes, and action items that… | `--run=<run-id>`, `--revert=<sha>`, `--incident=<id>`, `--notes=<path>` | `/postmortem --run=<run-id>` |
| `/triage-errors` | Use when asked what broke in production today or to go through Sentry errors: groups them, finds… | `--since`, `--env`, `--yes` | `/triage-errors [--since=24h] [--env=production] [--yes]` |

## Pack — performance

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/bundle-perf` | Use when asked why a web page loads slowly, why the bundle is big, or to check page-load speed or… | `--changed`, `--plan` | `/bundle-perf [routes \| --changed] [--plan]` |
| `/perf-audit` | Use when asked to audit, review or check performance, scaling or load readiness of a repo, folder… | — | `/perf-audit [base-branch \| path \| endpoint]` |
| `/perf-fix` | Use when asked to fix or close the findings of a /perf-audit or /bundle-perf report, one id or all. | `--all`, `--plan` | `/perf-fix [audit-report-path \| finding-id ... \| --all] [--plan]` |
| `/profile-perf` | Use when one endpoint, page, job or flow is slow and the cause is unknown. | `--plan` | `/profile-perf <endpoint \| page \| job \| flow> [--plan]` |

## Pack — product

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-requirements` | Use when asked to review a spec, ticket or requirements before building, or to audit what shipped… | `--spec`, `--repo`, `--classes`, `--feature=<slug>`, `--live=<url>` | `/audit-requirements [--spec <spec \| ticket \| path>] \| [--repo [--classes=fs,an,en,lr,tr] [--feature=<slug>] [--live=<url>]]` |
| `/define-success` | Use when asked how a change will be judged, before it ships: one success metric with its baseline… | `--readout` | `/define-success [<change or feature>] \| --readout <slug>` |
| `/frame-problem` | Use when asked whether something is worth building, or when a request names a solution and nobody… | — | `/frame-problem [<problem or feature request>]` |
| `/product-fix` | Use after /audit-requirements --repo, to close its findings: each gets a test that fails first, a… | `--all` | `/product-fix [audit-report-path \| finding-id ... \| --all]` |
| `/synthesize-research` | Use when asked what users are telling us, from material that exists: interviews, support tickets… | — | `/synthesize-research [<corpus or path>]` |
| `/to-questionnaire` | Use when a decision waits on someone who is not here (legal, finance, a client, the owner): writes… | — | `/to-questionnaire [<decision, or path to a brief / interview ledger>]` |
| `/triage-support` | Use when a customer message, chat or ticket is pasted: finds the feature in the code, says bug… | `--yes` | `/triage-support <message \| file> [--yes]` |

## Pack — security

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/dependency-vuln-check` | Use when asked to check, audit or review dependencies or packages before a release: known… | — | `/dependency-vuln-check` |
| `/secret-scan` | Use when a key, token or password may have leaked, before a repo goes public, or when asked to scan… | — | `/secret-scan` |
| `/security-audit` | Use when asked to audit, review or check code for security before a release, merge or handover, to… | `--working-tree`, `--run=<run-id>` | `/security-audit [base-branch] [--working-tree [--run=<run-id>]]` |
| `/security-fix` | Use when asked to fix, close or resolve the findings of a security audit or live scan: one finding… | `--all` | `/security-fix [audit-report-path \| finding-id ... \| --all]` |
| `/security-live-scan` | Read-only outside check of a running site or API you own: TLS, headers, exposed files, admin pages… | — | `/security-live-scan will send NON-DESTRUCTIVE requests to ONLY these hosts:` |
| `/threat-model` | Use before building or shipping a feature that touches login, payments, personal data, tenants or… | — | `/threat-model <feature>` |

## Pack — testing

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-test` | Add tests for a target file or feature, mirroring the repo's test framework and style, and prove… | `--review` | `/add-test [target] [--review]` |
| `/flaky-test-hunt` | Use when tests fail now and then, pass on a re-run, or fail only in CI. | `--detect` | `/flaky-test-hunt [pattern]` |
| `/run-tests` | Run the project's tests (what the changed files reach, a path, one feature, or all on the person's… | `--feature=<id>`, `--all` | `/run-tests <scope>` |
| `/tdd` | Build a feature or a fix test-first with the tdd-orchestrator agent. | — | `/tdd [feature]` |
| `/test-audit` | Use when asked to audit, review or check a test suite before a release, a rewrite or a handover, or… | `--whole-repo`, `--pass` | `/test-audit [base-branch] [--whole-repo]` |
| `/test-fix` | Use when asked to close, fix or work through the findings of a test audit. | `--all` | `/test-fix [audit-report-path \| finding-id ... \| --all]` |
| `/walk-scenarios` | Use when asked what can go wrong in ONE flow, or to walk it like a tester. | `--diff`, `--live`, `--max` | `/walk-scenarios <flow> [--diff [<base>]] [--live <local-url>] [--max=N]` |

## Pack — ui-ux

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-theme-variant` | Use when asked to add a theme, a dark mode, a tenant or brand skin, or a market variant to an app… | `--reimagine`, `--plan` | `/add-theme-variant <name>` |
| `/art-direct` | Use when asked for a new visual identity or direction, or to make a product look premium… | `--evolve`, `--yes`, `--direction`, `--canvas`, `--reimagine` | `/art-direct <scope>` |
| `/clone-design` | Use when asked to take the design system out of a site or screenshot, without its brand, as tokens… | — | `/clone-design <url-or-image> [<out-dir>]` |
| `/design-first` | Use when someone wants a design to look at before any code and does not know which command that is… | — | `/design-first <scope>` |
| `/design-review` | Use when asked to audit, review or check a screen, page, form, component or UI change for… | — | `/design-review [path\|screenshot]` |
| `/enhance-ui` | Use when asked to polish, improve or tidy the look of one screen or component with its layout kept… | — | `/enhance-ui the sidebar — complete` |
| `/grab-site` | Use when asked to copy or mirror a live website so it looks like the original: downloads the real… | — | `/grab-site <url> [<out-dir>]` |
| `/redesign` | Use when asked to redesign, rethink or rebuild one page, screen or flow whose layout or steps are… | — | `/redesign <description-or-path>` |
| `/ui-audit` | Use when asked to go through every page and make the design better with nobody steering, or when an… | — | `/ui-audit [<scope>]` |
| `/ui-crawl` | Use when asked to open every route of a frontend in a real browser and say what is broken: page and… | — | `/ui-crawl [<scope>]` |
| `/ui-crawl-fix` | Use when a /ui-crawl report exists and the same mechanical faults repeat across routes: buttons… | — | `/ui-crawl-fix [<class>]` |
| `/ui-sweep` | Use when asked to measure UI and UX quality across a whole frontend and fix it in stages, or before… | — | `/ui-sweep [<phase>]` |

## Domain commands — materialized when the domain is detected

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/audit-access-control` _(auth)_ | Use when asked to audit, review or check access control, permissions, roles, IDOR, or who can open… | — | `/audit-access-control [path]` |
| `/audit-admin-surface` _(admin)_ | Use when asked to audit, review or check the admin panel, back office, support console or… | — | `/audit-admin-surface [path]` |
| `/audit-api-contract` _(public-api)_ | Use when asked to audit, review or check a public, partner or external API before release, a new… | — | `/audit-api-contract [<path \| version>]` |
| `/audit-document-pipeline` _(document-generation)_ | Use when asked to audit, review or check how invoices, contracts, statements or other PDF and DOCX… | — | `/audit-document-pipeline [document type or path \| whole repo]` |
| `/audit-experiment` _(ab-testing)_ | Use when asked to audit, review or check an A/B test, an experiment or its result: do people keep… | — | `/audit-experiment [experiment id \| path]` |
| `/audit-form-handling` _(forms)_ | Use when asked to audit, review or check forms and what they submit: double orders on a second… | — | `/audit-form-handling [form, route or path \| whole repo]` |
| `/audit-integration` _(integrations)_ | Use when asked to audit, review or check an integration with an outside service (CRM, accounting… | — | `/audit-integration [<vendor or path>]` |
| `/audit-ledger` _(ledger)_ | Use when asked to audit, review or check a wallet, credits, balances, a journal, payouts or… | — | `/audit-ledger [<wallet, posting or path>]` |
| `/audit-media-pipeline` _(media-processing)_ | Use when asked to audit, review or check image or video processing (thumbnails, resizing… | — | `/audit-media-pipeline [<pipeline or path>]` |
| `/audit-moderation` _(moderation)_ | Use when asked to audit, review or check content moderation, user reports, bans or trust and… | — | `/audit-moderation [<content type or path>]` |
| `/audit-pipeline` _(data-pipeline)_ | Use when asked to audit, review or check a data pipeline, ETL, sync, backfill or warehouse load… | — | `/audit-pipeline [pipeline or path \| whole repo]` |
| `/audit-scheduling` _(scheduling)_ | Use when asked to audit, review or check bookings, appointments, calendars, availability, recurring… | — | `/audit-scheduling [<path \| feature>]` |
| `/audit-settings` _(settings)_ | Use when asked to audit, review or check settings, preferences, configuration or admin options, or… | — | `/audit-settings [<path \| key>]` |
| `/audit-state-machine` _(workflow)_ | Use when asked to audit, review or check statuses, a workflow, approval or order lifecycle, or why… | — | `/audit-state-machine [<entity \| path>]` |
| `/audit-streaming-delivery` _(streaming-delivery)_ | Use when asked to audit, review or check video or audio streaming, HLS, DASH, DRM, playback links… | — | `/audit-streaming-delivery [<path \| stream>]` |
| `/audit-tracking-plan` _(analytics)_ | Use when asked to audit, review or check analytics, tracking, events, a tracking plan or cookie… | — | `/audit-tracking-plan [path]` |
| `/audit-trail-verify` _(audit-log)_ | Use when asked to audit, review, check or verify an audit log, audit trail or activity history: is… | `--from`, `--to`, `--coverage-only`, `--integrity-only`, `--replica` | `/audit-trail-verify [--from <seq> --to <seq>] [--coverage-only \| --integrity-only] [--replica]` |
| `/compliance-audit` _(compliance)_ | Use when asked to audit, review or check privacy, GDPR or personal data: fields nobody listed, data… | `--full` | `/compliance-audit [module \| whole repo] [--full]` |
| `/dry-run-import` _(import)_ | Use when asked to check a data file before importing it, or to audit or review an import: which… | — | `/dry-run-import [file] [import type or path]` |
| `/flag-audit` _(feature-flags)_ | Use when asked to audit, review or check feature flags: old flags nobody removed, flags with no… | `--provider=<name>` | `/flag-audit [flag or path \| whole repo] [--provider=<name>]` |
| `/inspect-queue` _(background-jobs)_ | Use when asked whether a queue is healthy, why jobs are stuck, late, failing or run twice, or to… | `--dlq` | `/inspect-queue [queue] [--dlq]` |
| `/probe-cache` _(caching)_ | Use when asked to audit, review or check a cache: one user sees another's data, stale data after a… | — | `/probe-cache [entity, file or key \| whole repo]` |
| `/probe-limits` _(rate-limiting)_ | Use when asked to test, check or prove a rate limit, quota or throttle, or whether sign-in can be… | `--key`, `--count`, `--reset-wait`, `--target` | `/probe-limits <endpoint> [--key <test key>] [--count N] [--reset-wait] [--target <non-production url>]` |
| `/profile-report-query` _(reporting)_ | Use when asked to check, profile or audit a report, dashboard, export or analytics query: slow… | — | `/profile-report-query <report name \| path:line>` |
| `/prompt-eval` _(ai)_ | Use when asked to test, check or compare a prompt or model change: runs the saved cases through the… | `--case=<id>`, `--runs=<n>` | `/prompt-eval [--case=<id>] [--runs=<n>]` |
| `/replay-charge` _(payment)_ | Use when asked to test, check or debug payment handling: charges, refunds, disputes or a provider's… | — | `/replay-charge [<event or fixture>]` |
| `/replay-projection` _(event-sourced)_ | Use when a read model or view of an event-sourced system is wrong, stale, new or changed and must… | `--drop`, `--aggregate=<id>`, `--dry-run` | `/replay-projection <view> [--drop \| --shadow] [--aggregate=<id>] [--dry-run]` |
| `/scan-i18n-coverage` _(i18n)_ | Use when asked to audit, review or check translations, languages, Arabic or right-to-left: text… | — | `/scan-i18n-coverage [path or feature \| whole repo]` |
| `/search-audit` _(search)_ | Use when asked to audit, review or check search: results from another tenant, hidden or deleted… | `--index=<name>`, `--query`, `--tenant=<A>`, `--target=<url>`, `--explain`, `--raw` | `/search-audit [--index=<name>] [--query='<text>'] [--tenant=<A>] [--target=<url>] [--explain]` |
| `/simulate-renewal` _(subscriptions)_ | Use when asked to test, check or debug subscription billing: renewals, trials, failed payments… | `--fail`, `--exhaust` | `/simulate-renewal [<fixture>] [--fail] [--exhaust] [-u <local url>]` |
| `/simulate-webhook` _(webhook)_ | Use when asked to test, check or debug a webhook: webhook replay, a forged or changed message… | `--tamper` | `/simulate-webhook [<fixture>] [--tamper] [-u <non-production url>]` |
| `/tenant-leak-audit` _(multi-tenant)_ | Use when asked to audit, review or check whether one customer can see or change another's data in a… | — | `/tenant-leak-audit [<module or path>]` |
| `/test-notification` _(notifications)_ | Use when asked to test, check or debug email, SMS, push or WhatsApp sending: after changing a… | `--template=<name>`, `--channel=<email\|sms\|push\|whatsapp>`, `--provider=<name>`, `--to=<test recipient>`, `--debug` | `/test-notification [--template=<name>] [--channel=<email\|sms\|push\|whatsapp>] [--provider=<name>] [--to=<test recipient>] [--debug]` |
| `/test-realtime` _(real-time)_ | Use when asked to test, check or debug WebSockets, live updates, chat, presence or server-sent… | `--auth`, `--fanout`, `--burst`, `--reconnect`, `--negative`, `--target=<url>` | `/test-realtime [--auth] [--fanout] [--burst=1000] [--reconnect] [--negative] [--target=<url>]` |
| `/token-audit` _(ai)_ | Use when asked to audit, review or check AI cost or token use, or why the model bill grows: calls… | — | `/token-audit [path]` |
| `/upload-test` _(file-upload)_ | Use when asked to test, audit or check file uploads end to end: does a file arrive, get checked and… | `--file=<path>`, `--size=<n>`, `--type=<mime>`, `--eicar`, `--bomb`, `--target=<url>` | `/upload-test [--file=<path>] [--size=<n>MB] [--type=<mime>] [--eicar] [--bomb] [--target=<url>]` |

## Baseline — universal infra (repo + workspace)

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/catchup` _(repo)_ | Rebuild working context fast after /clear or a break. | — | `/catchup handoff` |
| `/cross-repo-task` _(workspace)_ | Orchestrate a feature that spans multiple sibling repos — contract-first, dependency-ordered, with… | — | `/cross-repo-task` |
| `/execute-plan` _(repo)_ | Execute a saved plan file produced by <command> --plan — implements its Steps + Outputs verbatim… | `--latest`, `--plan-id`, `--dry-run`, `--no-verify`, `--allow-dirty` | `/execute-plan .claude/plans/add-feature-prescription-filter-20260427-1430.md` |
| `/fix-bug` _(repo)_ | Use when something is broken, crashes, regressed or gives a wrong result, in any stack. | `--plan`, `--resume=<run-id>`, `--fast` | `/fix-bug <what is wrong> [--plan \| --resume=<run-id> \| --fast] [test word]` |
| `/migration-doctor` _(workspace)_ | Find real ledger / artifact issues across the workspace's per-repo migration ledgers. | — | `/migration-doctor` |
| `/migration-workspace-status` _(workspace)_ | Aggregate per-repo migration ledgers into a workspace-level status report. | `--repo=<name>`, `--phase=<N>`, `--show-deprecated` | `/migration-workspace-status` |
| `/project-map` _(workspace)_ | Dump the workspace registry or locate a concept across sibling repos. | — | `/project-map "<concept>"` |
| `/ship` _(repo)_ | Take uncommitted work from working tree → commit → push → PR, with a confirmation gate at every… | `--yes`, `--no-pr`, `--cleanup` | `/ship --yes` |
| `/sync-contract` _(workspace)_ | After an API contract change, find frontend consumers and propose synced edits. | — | `/sync-contract` |
| `/verify-plan` _(repo)_ | Verify that the implementation matches a plan generated by <command> --plan. | `--latest`, `--plan-id` | `/verify-plan .claude/plans/add-feature-prescription-filter-20260427-1430.md` |

---

_Duplicate names (e.g. `/refactor`, `/add-feature`, `/fix-bug`, `/cross-repo-task`, `/learn-from-task`) are pack-specialized variants — each appears under its own section with that pack's flags + summary._

