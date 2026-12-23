# Commands cheat sheet

> **Generated file — do not edit by hand.** Regenerate with `python3 scripts/gen-cheatsheet.py`.
> The CI gate `gen-cheatsheet.py --check` turns drift red, so this stays in lock-step with the command files —
> add or change a command and re-run the generator. Full prose lives in [`COMMANDS.md`](COMMANDS.md) + [`REFERENCE.md`](REFERENCE.md).

**234 commands** — core 17 · 24 packs (171) · domains 36 · baseline 10. Every field is derived from the command file (H1 + frontmatter); flags exclude not-supported / script / runner tokens.

Columns: **Command** (with its arg signature shown in the example) · **Summary** (first sentence of the command's description) · **Flags** (`—` = none documented) · **Example**.

## Sections

- [Core commands — global, run anywhere](#core-commands--global-run-anywhere) — 17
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
| `/roadmap` | Find what is still missing to finish the project, then plan the order to build it. | `--goal`, `--build`, `--status`, `--refresh`, `--dry-run`, `--exclude=<areas>`, `--no-table-stakes`, `--allow-dirty`, `--max-parallel=<N>` | `/roadmap [<scope>] [--goal "<intent>"] [--build [<N>]] [--status]` |
| `/scaffold-project` | Use for 'new project', 'from scratch', 'greenfield', 'build a product from nothing', or an ai/ideas… | `--name=<repo>`, `--stack=<key>`, `--no-prompt`, `--dry-run`, `--no-install`, `--no-claude-orchestration` | `/scaffold-project "<idea, or ai/ideas/<YYYYMMDD>-<slug>.md>"` |
| `/setup-project` | Use to 'set up Claude here', 'analyze this codebase and generate tooling', 'refresh my setup'… | `--create`, `--dry-run`, `--include=<pack>`, `--tools=<list>`, `--no-adapters`, `--lightweight`, `--max-subagents=<N>`, `--diff`, `--health`, `--include-runbooks` | `/setup-project ["<intent>"] [flags]` |
| `/setup-project-adapters` | Use for 'add Cursor / Windsurf / Cline support to this repo', 're-sync the adapters', 'push my rule… | — | `/setup-project-adapters [<tool>...]` |
| `/setup-project-health` | Use for 'is my setup stale', 'check setup health', 'are the conventions still in sync with the… | — | `/setup-project-health` |
| `/task` | Execute ONE tracker item end to end, close it against its requirement list, and write its status… | `--drain`, `--path` | `/task <ref> \| plan <ref> \| refine \| add <source> \| status \| next --drain [--path=full] [test word] [«من غير كومنت»]` |
| `/unify-surfaces` | Use when asked to put every table, form, header, tab bar, filter panel, button or validation in an… | `--surfaces=<list>`, `--dry-run`, `--canonical`, `--keep-ad-hoc`, `--status` | `/unify-surfaces --surfaces=tables,filters` |
| `/upgrade-dep` | Upgrade one dependency, framework or runtime to a named version, any stack, and prove nothing broke. | `--all`, `--security`, `--runtime`, `--stay-on-major`, `--ecosystem=<name>`, `--oracle=<command>`, `--no-codemod`, `--no-guide`, `--allow-prerelease`, `--dry-run` | `/upgrade-dep <plugin-a> --dry-run` |

## Pack — ai-engineering

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-ai-feature` | Build an LLM feature end-to-end — prompt/gateway wiring + structured output + retrieval (if RAG) +… | `--from-audit=<report: ai/audits/DATE-ai.md>`, `--all` | `/add-ai-feature [<feature>] \| --from-audit=<report: ai/audits/DATE-ai.md> [finding-id ... \| --all]` |
| `/add-eval-set` | Retrofit a regression-gating eval harness onto an existing LLM feature that has none — pick the… | `--plan` | `/add-eval-set <feature> [--plan]` |
| `/ai-audit` | Read-only AI/LLM audit: call-site inventory, every ai detector, trust rows routed to security… | `--plan-only` | `/ai-audit [base-branch] [--plan-only]` |

## Pack — algorithms

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/analyze-complexity` | Read-only algorithms audit: three detectors on the whole repo (--diff: last commit), refuted rows… | `--diff`, `--classes=<list>`, `--include-cli`, `--plan-only` | `/analyze-complexity [<path>] [--diff[=<base>]] [--classes=<list>] [--include-cli] [--plan-only]` |
| `/design-algorithm` | Design an algorithm to the scale's budget, prove it, ship it with property tests. | `--from-audit=<report: ai/audits/DATE-algorithms.md>`, `--all`, `--plan`, `--scale=<spec>`, `--budget=<class>`, `--candidates=<n>`, `--no-tests` | `/design-algorithm "dedup 5M event ids preserving first-seen order"` |

## Pack — align

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/align-fast` | Runs one align phase unattended: find-and-align per row in parallel waves (disjoint scopes, serial… | `--max-parallel=<N>`, `--scope=<path>`, `--exclude-tier=<list>`, `--re-audit`, `--dry-run`, `--allow-main`, `--gate-strict` | `/align-fast <N+1>` |
| `/align-final` | Final sweep — confirms every align row is verified, routed or accounted for across ALL phases… | `--re-audit`, `--re-scan`, `--strict` | `/align-final` |
| `/align-gate` | Phase exit gate for align: 17 checks over phase N — ledger state, line-level scope, re-detect zero… | — | `/align-gate <N>` |
| `/align-park` | Park a hairy alignment finding so it doesn't block the phase gate. | `--blocker=<idiom-missing \| cross-repo \| reviewer \| scope \| cadence \| other>`, `--unpark-after=<date \| event>`, `--no-confirm`, `--override-high` | `/align-park <id> [reason]` |
| `/align-phase` | Executes one align phase row by row: find-and-align per row (route, re-detect, EQ/VC/FN proof… | `--dry-run`, `--start-from=<row-id>`, `--stop-on-halt`, `--heavy`, `--max-parallel=<N>` | `/align-phase <N>` |
| `/align-plan` | Forces a phased alignment plan from the align ledger. | `--phases=<N>`, `--max-findings-per-phase=<N>`, `--strategy=<class\|domain\|mixed>`, `--exclude-class=<list>`, `--exclude-tier=<list>` | `/align-plan` |
| `/align-promote-tier` | Promote (or demote) an align ledger row's tier mid-fix. | `--reason` | `/align-promote-tier <finding-id> <new-tier> [--reason="<text>"]` |
| `/align-recheck` | Area-scoped align audit + fix: resolve \"the sidebar\" or a path, run align-detect fresh there… | `--no-confirm`, `--always-confirm`, `--max-matches=<N>`, `--register-ledger`, `--ledger-only`, `--class=<list>`, `--max-parallel=<N>`, `--dry-run`, `--allow-dirty`, `--re-detect-only`, `--rescan-fresh` | `/align-recheck the sidebar` |
| `/align-replan` | Regenerate the phased alignment plan from the current ledger state. | `--re-scan-first`, `--include-drifted`, `--phases=<N>`, `--preserve-verified`, `--include-parked`, `--max-findings-per-phase=<N>`, `--strategy=<class\|domain\|mixed>` | `/align-replan` |
| `/align-rollback` | Roll back an alignment phase. | `--dry-run`, `--cascade`, `--no-confirm` | `/align-rollback <N>` |
| `/align-scan` | Read-only align audit: oracle map, every align and owner detector dispatched, each candidate… | `--changed`, `--scope=<path>`, `--with-owners`, `--first-run`, `--max-subagents=<N>` | `/align-scan [--changed <base>] [--scope=<path>] [--with-owners] [--first-run] [--max-subagents=<N>]` |
| `/align-status` | Read ai/align/ledger.md and report per-finding state, blockers, stalled rows, and aggregate… | `--phase=<N>`, `--class=<list>`, `--stalled`, `--blockers`, `--summary`, `--json` | `/align-status` |
| `/align-unpark` | Reverse /align-park. | — | `/align-unpark <id> [reason]` |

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
| `/add-data-model` | Author a new warehouse model (staging / intermediate / fact / dimension) in the project's own… | `--layer`, `--grain` | `/add-data-model <model-name> [--layer staging\|intermediate\|mart] [--grain "<one sentence>"]` |
| `/audit-data-model` | Audit the analytical model: probed grain, joins, SCD, conformance. | `--layer` | `/audit-data-model [<scope>] [--layer mart\|intermediate\|staging]` |
| `/audit-data-quality` | Read-only data audit: ten detectors, class ledger, refuted findings, verdict. | `--whole-repo`, `--classes` | `/audit-data-quality [base-branch] [--whole-repo] [--classes=IN,OR,…]` |
| `/backfill-plan` | Plan a safe backfill or reprocess of a warehouse model — bounded scope, shadow target, cost and… | `--from`, `--to`, `--reason` | `/backfill-plan <model> [--from <date>] [--to <date>] [--reason "<why>"]` |
| `/data-fix` | Close data audit findings failing-first; re-scan the class. | `--all`, `--write-tests` | `/data-fix [report-path \| finding-id ... \| --all] [--write-tests]` |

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
| `/audit-cost-attribution` | Who owns the spend: allocation keys in code and coverage by dollar from an export. | `--period`, `--export=<FOCUS or CUR path>` | `/audit-cost-attribution [--period <billing-period>] [--export=<FOCUS or CUR path>]` |
| `/cost-guardrails` | Fix cost findings failing-first (--from-audit) or install guardrails proven offline. | `--from-audit`, `--all`, `--scope` | `/cost-guardrails [--from-audit <report> \| finding-id ... \| --all] [--scope <account\|project\|service\|env>]` |
| `/cost-model` | Unit economics from a billing export: driver tree, cost per unit, declared expectation. | `--refresh`, `--export=<FOCUS or CUR path>` | `/cost-model [<unit>] [--refresh] [--export=<FOCUS or CUR path>]` |
| `/cost-review` | Read-only cost audit: finops detectors, pricing step, coverage ledger, verdict. | `--whole-repo`, `--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>`, `--export=<path>`, `--flow-logs=<path>` | `/cost-review [base-branch] [--whole-repo] [--classes=<BG,TG,PS,FQ,ST,EG,PX,UE>] [--export=<path>] [--flow-logs=<path>]` |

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
| `/audit-iam` | Audit IAM (cloud + service) policies for least-privilege violations, dead permissions, overly-broad… | — | `/audit-iam` |
| `/cost-audit` | Cloud cost audit. | — | `/cost-audit` |
| `/infra-audit` | Read-only infrastructure audit: IaC, DR, serverless, k8s, edge, DNS/TLS, network; class ledger and… | `--whole-repo`, `--classes=<family,…>`, `--env=<overlay\|values\|workspace>`, `--plan`, `--kind`, `--live=<context\|profile>` | `/infra-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--env=<overlay\|values\|workspace>] [--plan] [--kind] [--live=<context\|profile>]` |
| `/infra-fix` | Close /infra-audit findings, failing-first at each oracle tier, with a full re-scan. | `--all`, `--kind`, `--live=<context\|profile>` | `/infra-fix [audit-report-path \| finding-id ... \| --all] [--kind] [--live=<context\|profile>]` |
| `/k8s-generate` | Generate production-ready k8s manifests (Deployment, Service, Ingress, HPA, PDB, NetworkPolicy). | — | `/k8s-generate <service>` |
| `/provision-tier` | Provision a new environment tier (dev / staging / prod / DR). | — | `/provision-tier` |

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
| `/compare-v1` | Read-only V1↔V2 parity audit: paired lanes plus six detectors, refuted by @parity-auditor; 48-class… | `--whole-repo`, `--v1=<path>`, `--v2=<path>`, `--v1-inventory=<dir>`, `--mig=<dir>`, `--pin=<sha>`, `--live-v1`, `--classes=<family,…>`, `--runs=<dir>`, `--out=<file>` | `/compare-v1 [<feature> \| --whole-repo] [--v1=<path>] [--v2=<path>] [--v1-inventory=<dir>] [--mig=<dir>] [--pin=<sha>] [--live-v1] [--classes=<family,…>] [--runs=<dir>] [--out=<file>]` |
| `/cross-repo-task` | Track and drive cross-repo blockers in V1↔V2 migration. | `--upstream=<repo>`, `--owner=<name>`, `--contract=<spec>`, `--status=<open\|in-flight\|landed\|abandoned>`, `--stale`, `--evidence=<url>`, `--reason=<text>`, `--severity=<low\|medium\|high\|critical>`, `--upstream-pr=<url>` | `/cross-repo-task drain` |
| `/draft-phase-adrs` | Reads phase-N.md summary + per-feature audits, drafts one ADR per P0 finding + cross-cutting… | `--include-cross-cutting`, `--exclude-features` | `/draft-phase-adrs <N> complete:` |
| `/find-and-fix` | Default V1→V2 port loop for one ledger row: detect, decide, fix, re-detect, verify, record. | `--from-audit=<report>`, `--plan`, `--from-plan`, `--pair-inventory=<run dir>` | `/find-and-fix <feature>:` |
| `/migrate` | One command V1→V2 port. | `--plan`, `--from-plan`, `--dry-run`, `--allow-dirty`, `--max-parallel=<N>`, `--exclude=<scope>`, `--include-dead`, `--surface-blockers`, `--re-detect-fields`, `--status`, `--refresh`, `--resume`, `--reset`, `--ignore-ledger`, `--re-audit`, `--include-superseded`, `--restart` | `/migrate the orders module` |
| `/migration-deprecate` | Mark a V1 feature as deprecated — it will NOT be ported to V2. | `--adr=<NNNN>`, `--reason=<text>`, `--tenant-impact=<low\|medium\|high>`, `--symbol=<name>` | `/migration-deprecate <feature-id>` |
| `/migration-fast` | One-shot deep-migration phase runner. | `--feature=<id>`, `--max-features=<N>`, `--max-parallel=<N>`, `--serial`, `--no-gate`, `--strict-clean`, `--re-audit` | `/migration-fast <N> complete:` |
| `/migration-final` | Final sweep — confirms every feature in the ledger is done + parity-passing across ALL phases. | `--re-audit`, `--no-retirement` | `/migration-final` |
| `/migration-gate` | Phase exit gate. | — | `/migration-gate <N>` |
| `/migration-park` | Park a hairy feature so it doesn't block the phase gate. | `--blocker=<type>` | `/migration-park <feature-id>` |
| `/migration-phase` | Executes one migration phase. | `--feature=<id>`, `--audit-only`, `--chain`, `--heavy`, `--stop-on-halt` | `/migration-phase 8 --audit-only` |
| `/migration-plan` | Forces a phased migration plan from the scan output. | `--phases=<N>`, `--max-features-per-phase=<N>`, `--max-parallel=<N>` | `/migration-plan` |
| `/migration-promote-tier` | Promote (or demote) a migration ledger row's tier mid-port. | `--reason` | `/migration-promote-tier <feature-id> <new-tier> [--reason="<text>"]` |
| `/migration-recheck` | Independent V1↔V2 spot-check + fix. | `--phase=<N>`, `--no-confirm`, `--always-confirm`, `--max-matches=<N>`, `--ledger-only`, `--max-parallel=<N>`, `--dry-run`, `--allow-dirty`, `--re-detect-only`, `--v1-commit=<sha>`, `--match-on` | `/migration-recheck the sidebar` |
| `/migration-replan` | Regenerate the phased migration plan from the current ledger state. | `--re-scan-first`, `--include-drifted`, `--phases=<N>`, `--preserve-passed` | `/migration-replan` |
| `/migration-rollback` | Roll back a migration phase. | `--snapshot=<dir>`, `--keep-audits`, `--dry-run` | `/migration-rollback <N>` |
| `/migration-scan` | Deep V1↔V2 inventory at a pinned V1 snapshot: maps every V1 feature to its V2 location or… | `--scope`, `--include-deferred`, `--since=<commit>`, `--include-deprecated=<re-scan\|skip>`, `--include-dead`, `--external-consumer=<feature-list>`, `--in-development=<feature-list>`, `--pin=<sha\|ref>`, `--record-v1-inventory`, `--workspace`, `--caller-evidence=<path:line>` | `/migration-scan` |
| `/migration-status` | Read ai/migration/ledger.md and report per-feature state, blockers, stalled rows, and aggregate… | — | `/migration-status` |
| `/migration-sync` | Incremental V1→V2 sync. | `--since`, `--analyze-only`, `--no-pull`, `--until=<sha\|tag>`, `--bootstrap`, `--plan`, `--dry-run`, `--offline`, `--v1-branch=<name>`, `--allow-dirty`, `--max-parallel=<N>`, `--include-dead`, `--no-boot-check`, `--re-audit-touched` | `/migration-sync [<scope>]` |
| `/migration-unpark` | Reverse /migration-park. | — | `/migration-unpark <feature-id>` |
| `/port-feature` | Per-feature V1→V2 port orchestrator. | `--heavy`, `--simple`, `--no-prompt`, `--resume`, `--advance`, `--depend-on-v1`, `--overwrite-v2`, `--merge-existing`, `--override-paths`, `--unattended`, `--plan`, `--from-plan` | `/port-feature` |

## Pack — mobile

| Command | Summary | Flags | Example |
|---|---|---|---|
| `/add-feature` | Mobile lane preset of the delivery /add-feature — hands it the ask with --lane=mobile. | `--lane` | `/add-feature --lane=mobile <the ask, verbatim, with every flag the user passed>` |
| `/add-screen` | Add a new screen — full chain — route + screen component + navigation wiring + state + i18n + a11y… | — | `/add-screen` |
| `/mobile-audit` | Read-only mobile audit: lifecycle, a11y, perf, offline, store, platform; device-proved ledger and… | `--whole-repo`, `--classes=<family,…>`, `--device=<name>`, `--profile` | `/mobile-audit [base-branch] [--whole-repo] [--classes=<family,…>] [--device=<name>] [--profile=L1\|L2]` |
| `/mobile-fix` | Close /mobile-audit findings, failing-first on a device, across the class. | `--all`, `--device=<name>` | `/mobile-fix [audit-report-path \| finding-id ... \| --all] [--device=<name>]` |
| `/optimize-bundle` | Mobile bundle-size + cold-start optimization. | — | `/optimize-bundle` |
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
| `/audit-requirements` | Product audit: --spec reviews requirement prose; --repo finds half-built features, tracking-plan… | `--spec`, `--repo`, `--classes`, `--feature=<slug>`, `--live=<url>` | `/audit-requirements [--spec <spec \| ticket \| path>] \| [--repo [--classes=fs,an,en,lr,tr] [--feature=<slug>] [--live=<url>]]` |
| `/define-success` | Define what success and damage look like before a change ships — the success metric with a baseline… | `--readout` | `/define-success [<change or feature>] \| --readout <slug>` |
| `/frame-problem` | Produce the problem brief before anyone designs a solution — who has it, what evidence says so… | — | `/frame-problem [<problem or feature request>]` |
| `/product-fix` | Close /audit-requirements --repo findings: failing test first per class, root-cause fix, owning… | `--all` | `/product-fix [audit-report-path \| finding-id ... \| --all]` |
| `/synthesize-research` | Turn raw research material — interview notes, support tickets, session recordings, sales notes… | — | `/synthesize-research [<corpus or path>]` |
| `/to-questionnaire` | Turn the decisions you cannot make alone into a questionnaire for the person who can — each… | — | `/to-questionnaire [<decision, or path to a brief / interview ledger>]` |
| `/triage-support` | One customer message to a decision: find the feature it is about in the code, say whether it is a… | `--yes` | `/triage-support <message \| file> [--yes]` |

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
| `/audit-access-control` _(auth)_ | Audit every endpoint for broken access control — enumerate endpoint × who-can-call-it × the… | — | `/audit-access-control` |
| `/audit-admin-surface` _(admin)_ | Enumerate every admin / back-office endpoint + action and audit each for authorization granularity… | — | `/audit-admin-surface` |
| `/audit-api-contract` _(public-api)_ | Audit the public / external API surface — versioning, deprecation safety, key… | — | `/audit-api-contract` |
| `/audit-document-pipeline` _(document-generation)_ | Audit a specific document (PDF / DOCX / print) pipeline — where the renderer is invoked, sync vs.… | — | `/audit-document-pipeline` |
| `/audit-experiment` _(ab-testing)_ | Audit a specific experiment — deterministic/stable bucketing, server-vs-client identity, exposure… | — | `/audit-experiment` |
| `/audit-form-handling` _(forms)_ | Audit a specific form / submit handler — server-side validation, CSRF, idempotency… | — | `/audit-form-handling` |
| `/audit-integration` _(integrations)_ | Audit a specific third-party integration — token storage, refresh, per-tenant isolation… | — | `/audit-integration` |
| `/audit-ledger` _(ledger)_ | Audit a specific money-movement path — immutability, the balance invariant, money type… | — | `/audit-ledger` |
| `/audit-media-pipeline` _(media-processing)_ | Audit a specific media pipeline end-to-end — codec invocation site, sync vs async, magic-byte… | — | `/audit-media-pipeline` |
| `/audit-moderation` _(moderation)_ | Audit the content-moderation pipeline — where UGC enters, scan coverage (pre/post-publish + edit… | — | `/audit-moderation` |
| `/audit-pipeline` _(data-pipeline)_ | Audit a specific data pipeline (ETL / batch / backfill / CDC / warehouse load) end-to-end — sink… | — | `/audit-pipeline` |
| `/audit-scheduling` _(scheduling)_ | Audit a calendar / availability / booking / recurrence feature — timezone storage, RRULE vs naive… | — | `/audit-scheduling` |
| `/audit-settings` _(settings)_ | Audit the settings/configuration subsystem — store, precedence resolver, typing/validation, secret… | — | `/audit-settings` |
| `/audit-state-machine` _(workflow)_ | Audit an entity's state machine — locate the status field + transitions, reconstruct the actual… | — | `/audit-state-machine` |
| `/audit-streaming-delivery` _(streaming-delivery)_ | Audit a specific stream end-to-end — manifest generation + cache, byte-range/206 segment serving… | — | `/audit-streaming-delivery` |
| `/audit-tracking-plan` _(analytics)_ | Inventory every tracking call-site, match it against the declared tracking plan, and flag drift… | — | `/audit-tracking-plan` |
| `/audit-trail-verify` _(audit-log)_ | Verify the audit trail end-to-end — recompute the hash chain / sequence integrity against the… | `--from`, `--to`, `--coverage-only`, `--integrity-only`, `--replica` | `/audit-trail-verify --from 1 --to 50000` |
| `/compliance-audit` _(compliance)_ | Scan the codebase for PII fields, verify retention + deletion + export coverage, audit log presence… | `--full` | `/compliance-audit` |
| `/dry-run-import` _(import)_ | Validate a bulk-import file / endpoint WITHOUT committing — detected schema vs. spec, per-row… | — | `/dry-run-import` |
| `/flag-audit` _(feature-flags)_ | Inventory every feature flag in code — site count, age, ownership, rollout state, eval rate. | `--provider` | `/flag-audit` |
| `/inspect-queue` _(background-jobs)_ | Dump queue health — depth, oldest-job-age, failed count, throughput. | `--dlq` | `/inspect-queue` |
| `/probe-cache` _(caching)_ | Probe a specific cache usage — key scope (tenant/permission/version), TTL (bounded? jittered?)… | — | `/probe-cache` |
| `/probe-limits` _(rate-limiting)_ | Fire a controlled burst at a target endpoint (LOCAL / STAGING ONLY) to verify the rate limit… | `--count`, `--reset-wait` | `/probe-limits` |
| `/profile-report-query` _(reporting)_ | Profile a specific report / analytics query — plan, row count, replica targeting, and tenant-scope… | — | `/profile-report-query` |
| `/prompt-eval` _(ai)_ | Run golden prompt evaluations — send a fixed set of customer messages through the real… | `--case` | `/prompt-eval` |
| `/replay-charge` _(payment)_ | Replay a recorded payment provider webhook / charge event against the local dev server to verify… | — | `/replay-charge` |
| `/replay-projection` _(event-sourced)_ | Rebuild a read-model projection from the event store. | `--name`, `--drop`, `--aggregate`, `--dry-run`, `--id` | `/replay-projection order_summary --drop` |
| `/scan-i18n-coverage` _(i18n)_ | Scan a codebase for i18n defects — hardcoded user-facing strings, missing/orphan catalog keys per… | — | `/scan-i18n-coverage` |
| `/search-audit` _(search)_ | Run realistic queries against the search engine; verify tenant scoping, relevance ordering, no… | `--index`, `--query`, `--target`, `--explain`, `--tenant`, `--raw`, `--no-tenant-filter` | `/search-audit` |
| `/simulate-renewal` _(subscriptions)_ | Replay a subscription renewal cycle (and a failed-renewal / dunning cycle) against the local dev… | `--fail`, `--exhaust` | `/simulate-renewal` |
| `/simulate-webhook` _(webhook)_ | Replay a WhatsApp webhook fixture against the local (or staging) API, with valid HMAC. | `--tamper` | `/simulate-webhook` |
| `/tenant-leak-audit` _(multi-tenant)_ | Scan the codebase for tenant-isolation leaks — queries and repo methods missing tenant_id filters. | — | `/tenant-leak-audit` |
| `/test-notification` _(notifications)_ | Send a notification through every wired channel to a test recipient with full headers + delivery… | `--template`, `--channel`, `--to`, `--provider`, `--debug` | `/test-notification` |
| `/test-realtime` _(real-time)_ | Open a WebSocket / SSE connection, send N messages, verify ordering, delivery, auth, reconnect… | `--auth`, `--fanout`, `--burst`, `--reconnect`, `--negative`, `--target` | `/test-realtime` |
| `/token-audit` _(ai)_ | Scan the codebase for prompt bloat, unbounded contexts, and missing cost accounting. | — | `/token-audit` |
| `/upload-test` _(file-upload)_ | End-to-end upload smoke — request presigned URL, PUT to S3, trigger backend completion, verify… | `--file`, `--size`, `--type`, `--bomb`, `--eicar`, `--target` | `/upload-test` |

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

