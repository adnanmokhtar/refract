# Commands

What each command does, when to use it, how to call it, its flags and what it leaves behind. The command's own page is the source; this file is the short version. Every flag of every command is in the generated [`CHEATSHEET.md`](CHEATSHEET.md); behaviour that spans several commands is in [`REFERENCE.md`](REFERENCE.md).

- **Global commands** live in [`commands/`](../commands/) and work in any repo.
- **Generated commands** are installed in your project by `/setup-project`, by pack.

## Table of contents

- [Commands at a glance](#commands-at-a-glance)
- [Setup](#setup)
- [Start work](#start-work)
- [Generated commands (in target repo)](#generated-commands-in-target-repo)
- [Improve a whole project](#improve-a-whole-project)
- [`--plan`: write a plan, build later](#--plan-write-a-plan-build-later)
- [Common workflows](#common-workflows)
- [Where things live](#where-things-live)

---

## Commands at a glance

| You want to | Command | Changes code? |
|---|---|---|
| Say what you want in your own words | `/do <request>` | yes, or hands over |
| Work on a card of your tracker | `/task <ref>` | yes |
| Set up a repo, or refresh its setup | `/setup-project` | setup files only |
| Give other AI tools the same setup | `/setup-project-adapters` | adapter files only |
| Check that the setup is still healthy | `/setup-project-health` | no |
| Start a product from nothing | `/scaffold-project "<idea>"` | new project |
| Turn a rough idea into a ready prompt | `/refine-prompt "<idea>"` | no |
| Find what is missing and plan the order | `/roadmap` | only with `--build` |
| Enforce rules the project already has | `/align [<scope>]` | yes |
| Fix the structure, then speed it up | `/optimize [<scope>]` | yes |
| Restructure one named target | `/refactor <target>` | yes |
| Finish something that works but looks unfinished | `/polish [<scope>]` | yes |
| Rank what is wrong on every axis | `/audit [<scope>]` | only when you type it |
| Make every table, form or header the same | `/unify-surfaces` | yes |
| Upgrade a dependency or a runtime | `/upgrade-dep <name>@<version>` | yes |
| Port V1 to V2 | `/migrate [<scope>]` | yes |
| Merge open PRs into a branch, checked together | `/merge-to <target>` | merges |
| Give one bounded task to another CLI | `/delegate "<task>" --to=<cli>` | the other CLI does |
| Find what slows the work or lets faults through, and fix that | `/review-workflow` | the setup, never product code |
| Save what a task taught, test it, look it up | `/learn-from-task`, `/eval`, `/recall` | knowledge files only |

**Who can start a command** ([`visibility-levels.json`](../templates/governance/visibility-levels.json)):

- **Ways in:** every command you might ask for in plain words, and the skills that do a job by themselves. Listed with a description, so "this page is slow" opens `/profile-perf` without its name.
- **Helpers:** what a command or an agent calls for you (most `-scan` skills, the `-fix` commands). Listed by name only. `/setup-project` writes this into `.claude/settings.json` (`skillOverrides`, and `skillListingBudgetFraction` when you set none) and never changes an entry you set. People on a 200K window: `apply-skill-overrides.sh <repo> --apply --small-window` keeps only the five front doors in full.
- **D, hard to undo:** only you type them; `/do` prints the line and stops. They are `/deploy-stage`, `/release`, `/rollback-deploy`, `/provision-tier`, `/security-live-scan`, `/migrate`, `/migration-fast`, `/migration-phase`, `/migration-sync`, `/migration-rollback`, `/migration-park`, `/migration-unpark`, `/migration-deprecate`, `/migration-promote-tier`, `/port-feature`, `/delegate`, `/merge-to`, `/setup-project`, `/setup-project-adapters`.

---

## Setup

### `/setup-project`

Reads the repo and installs commands, agents, skills, rules and an `ai/` knowledge folder that fit it. It shows its plan and **waits for your OK** before it writes.

```
/setup-project ["<intent>"] [flags]
```

It picks the mode; a flag forces one.

| Mode | When | What it does |
|---|---|---|
| CREATE (`--create`) | an empty or new repo | first setup |
| ENHANCE (`--enhance`) | code with no setup, or with part of one | adds what is missing, keeps yours |
| REFRESH (`--refresh`) | the setup is old | backs up, reads what it knew, writes it again |
| REFINE (`--refine`) | the setup works but reads as generic | studies the code deeper; rewrites only the `## Project-specific` blocks |
| UPGRADE (`--upgrade`) | an older setup format | runs the setup migrations, then REFRESH |

| Flag | Meaning |
|---|---|
| `--dry-run` | stop at the plan; the backup, the reports and the code profile are still written |
| `--yes` | approves the plan in advance |
| `--include=<pack>[,<pack>]` | **add** a pack or signal that was not detected. It never narrows the list |
| `--tools=<list\|auto>`, `--add-tool=<name>` | which AI tools get adapters |
| `--no-adapters` | skip the adapters |
| `--lightweight` | a small top-up: no deep study of the code; the report says what was sampled |
| `--max-subagents=<N>` | how many readers run side by side (8) |
| `--diff` | how far the installed packs are behind this repo. Read-only |
| `--health` | the health check. Read-only |
| `--validate-schemas` | check the generated config files |
| `--include-incidents=<path>`, `--include-runbooks` | REFINE only: read past incidents; write runbooks |

Rarer flags (`--minimal`, `--wizard`, `--lang`, `--force-replace-all`, `--force-keep-all`, `--backup-dir`, `--no-backup`, `--no-telemetry`, `--plateau-*`) and what happens when two flags disagree: [`templates/quick-start.md`](../templates/quick-start.md).

**Leaves:** `.claude/`, `ai/`, `CLAUDE.md`, `AGENTS.md`, the adapters, a backup in `.claude/backups/`, and an audit whose exit code is the verdict. After several REFINE runs it says `PLATEAU-DEEP` (nothing more to learn) or `PLATEAU-WEAK` (nothing more to read, but still shallow).

Page: [`commands/setup-project.md`](../commands/setup-project.md).

### `/setup-project-adapters`

Copies the setup from `.claude/` to the other AI tools of the repo: Cursor, OpenCode, Aider, Continue, Cline, Windsurf, Copilot, Codex, Gemini and others, twelve in all. One direction only.

```
/setup-project-adapters                 # every tool already set up here
/setup-project-adapters cursor opencode
```

Use it after you edited `.claude/` by hand, or to add a tool. It asks before it adds a tool you did not name, and ends with `audit-adapter-coverage.sh`. What each tool must receive: § Per-adapter minimum output of [`its page`](../commands/setup-project-adapters.md).

### `/setup-project-health`

Read-only, twelve checks: digest freshness, ADR coverage, convention drift, budgets, dead files, adapters, markers and anchors, setup version, whether a person approved what setup read from the code, plan support and product context. Each line is `ok`, `warn`, `fail` or `n/a`; the whole is `healthy`, `drifting`, `stale` or `broken`. Exit code 0 for ok or warn, 1 for a failure, 2 for wrong usage, so a script can run it.

Not the same as `/check-health`, which looks at the **code**.

### `/scaffold-project`

A running project from an idea.

```
/scaffold-project "<idea, or ai/ideas/<date>-<slug>.md>" [--name=<repo>] [--into=<dir>] [--stack=<key>]
```

It stops three times for you: the stack, the architecture and look, then the plan. It refuses a folder that is not empty, and is done only when the app starts and its first page renders at phone and desktop width. Then it prints `/setup-project --create`.

`--stack`: `nextjs-saas`, `vite-react-spa`, `nuxt-shop`, `sveltekit-app`, `astro-marketing`, `expo-mobile`, `nest-api`. Others: `--no-prompt`, `--dry-run`, `--no-install`, `--no-claude-orchestration`.

---

## Start work

### `/do`

Say it in your own words. A line, small or medium change is built right there: the test first, then one review. Anything larger or more special goes to the command that owns it.

```
/do enhance the sidebar with cleaner padding
/do why is the order list slow
/do --route-only <request>      # name the command, run nothing
```

- It asks one question when it cannot tell what you mean, and stops with the nearest commands when nothing fits.
- Several requests in one message: it confirms the order; with more than three it asks which comes first.
- A level D command is printed for you to type, never run.
- Each run adds a line to `ai/_history.md`.

You already know the command? Type it; routing only adds a step.

### `/task`

Takes one card of Trello, Jira, Linear or GitHub from reading it to an open pull request, and writes the result back. Setup: [`TASK-PROVIDERS.md`](TASK-PROVIDERS.md).

| Call | Does |
|---|---|
| `/task <url \| key \| next>` | build one card |
| `/task plan <ref>` | read it, write its plan, stop |
| `/task refine` | study every waiting card and post only the open questions. Builds nothing |
| `/task add <source>` | turn a spec, plan or audit into cards; asks once before it creates them |
| `/task status [--since=7d]` | what is done, waiting and stuck |
| `/task next --drain` | the cards of the pick lists, one session each, two at a time (stops after 5 built, or `--max=N`) |

**One card, one file.** It says when the card is done, every place it reaches, the questions, the plan, the review and what must be known before production (`taskFile` in `.claude/task-flow.json`, else `ai/tasks/<key>.md`). The size (line, small, medium, large) decides how much planning and review it gets; money, permissions and database shape add one more reader. `card-file.py check` must pass before the card moves.

**It ends** with a pull request, "How to test" on the card, and the card in review. It **never merges, deploys or marks a card Done**.

`--path=full` opens the longer path with a run record and every reviewer; only a person asks for it. In that path each finding of a review closes as `decided`, `answered` or `asked — Q<n>`, or as fixed. The other flags (`--here`, `--sessions`, `--from`, `--to`, `--review-only`, `--no-writeback`, `--ask`) and the board settings are in [`task-full.md`](../templates/snippets/task-full.md).

### `/refine-prompt`

Turns a rough idea or ticket into a prompt file that is ready to run, and names the command to run it with. It never runs it.

```
/refine-prompt "<rough idea>" [--interview] [--no-prompt]
cat ticket.txt | /refine-prompt -
```

`--interview` asks in rounds, up to four, and marks what you did not answer as deferred; it never answers for you. The file goes to `ai/prompts/<date>-<slug>.md`, or `ai/ideas/` for a new product.

### `/delegate`

Gives **one bounded task** to another coding CLI on this machine, then reads the diff it made.

```
/delegate "extract the retry duplication in src/clients/ into one helper" --to=codex --gate="npm test"
```

`--to`: `claude`, `codex`, `cursor-agent`, `opencode`, `aider`, `cline`, `gemini`, `kimi`, `qwen`, `copilot`.

| Flag | Meaning |
|---|---|
| `--gate=<cmd>` | the check that must pass afterwards |
| `--read-only` | a second opinion; a change is detected and reported, not prevented |
| `--files=<globs>` | the files it may touch |
| `--session=<id>` | continue a session (`claude`, `codex`, `cursor-agent`, `gemini`, `copilot`) |
| `--max-rounds=<N>` | correction rounds, 1 by default, at most 3 |
| `--model=<id>`, `--timeout=<dur>` (30m), `--allow-dirty`, `--dry-run`, `--plan` | |

The relay never commits; you decide after the review. Results are in `.claude/delegate/<time>-<cli>/`. Exit codes and the checks on the diff: [`REFERENCE.md`](REFERENCE.md#delegate--handing-one-task-to-another-cli). Several tasks at once, or a task that needs your judgement midway, do not belong here.

### `/merge-to`

Merges the open pull requests you name into a branch, after it checks what they break **together**.

```
/merge-to staging #41 #42 [--dry-run]
```

It puts migrations in order, solves conflicts on a `merge/<branch>-into-<target>` branch, runs the tests the joined diff reaches, looks for changed code no test runs, and has the overlaps read. It leaves a list for the tester in `ops-local/merge-to/`. It never deploys and never cherry-picks. You type it yourself.

### `/roadmap`

For an unfinished project: finds what is missing, half built or not connected, then plans the order.

```
/roadmap [<scope>] [--goal "<intent>"]     # the plan
/roadmap --build [<N>]                     # build one phase, then stop
```

Also `--status`, `--refresh`, `--dry-run`, `--exclude=<areas>`, `--no-table-stakes`, `--allow-dirty`, `--max-parallel=<N>`. The plan is `ai/roadmap/plan.md`.

### `/review-workflow`

Reviews the way of working, not the code: run it after a week of cards.

```
/review-workflow [--since=<date | days>] [--parts=<n>] [--replay=<card>] [--list]
```

The way of working is thirteen parts, from understanding a card to its release. Each review takes the next ones, marks each `holds` or `open` in `ai/workflow-reviews.md`, and the next review goes on from there; when all hold, a new round begins. It opens with the stages each finished card went through, because a stage that happens on one card and not on its like is a fault of the workflow.

`workflow-measure.py` reads this machine's session records and the cards' files: where the minutes went, what was refused or went red again and again, which rules were opened only after the code, what readers found after it, and which agents, skills, commands and pages no work opened, with why. The command finds the cause of the dearest ones, fixes them (in Refract when another project would meet them), tries the fix on past cards, and keeps one row in `ai/workflow-reviews.md` so the next run compares numbers. `--list` stops at the list. Removing a test, spending, a server or a release waits for your word.

### `/learn-from-task`, `/eval`, `/recall`

From the learning pack.

- **`/learn-from-task`**, after a task: writes its decisions, corrections, patterns and failures into `ai/dynamic/` and `ai/failures/_index.md`, each with its source, then asks once which to keep. Turning one into a formal pattern or ADR is `/promote-pattern` or `/promote-decision`. Nothing else happens by itself afterwards.
- **`/eval`** `[--case <slug>] [--coverage] [--seed [rules|conventions|failures]]`: asks saved questions of a reader that has only your knowledge files, and scores the answers in `ai/evals/_scorecard.md`. `--coverage` only counts what no case guards.
- **`/recall <query>`** `[--kind=] [--owner=] [--since=] [--limit=] [--format=text|json|paths]`: searches that memory and gives `path:line` pointers. Open them before you rely on them. How it searches: [`RETRIEVAL.md`](RETRIEVAL.md).

---

## Generated commands (in target repo)

`/setup-project` installs these by pack. A pack that was not detected is added with `/setup-project --include=<pack>`.

Most packs share one shape: **`/<pack>-audit`** reads every file, asks its questions, tries to disprove each finding, and writes a report with a verdict (`GO`, `GO-UNVERIFIED` or `NO-GO`) and changes no code. One reader does it; above about 60 files the files are split among at most four helpers. A detector skill opens only when a finding needs proof.

**`/<pack>-fix`** takes that report, or single findings, or `--all`, and closes them one at a time with a check that fails first. Reports are in `ai/audits/`.

### Baseline track

In every project.

| Command | Purpose |
|---|---|
| `/fix-bug <what is wrong>` | root cause, a test that fails first, the fix in every place with the same fault, one review. `--fast` for an emergency, `--plan`, `--resume=<run-id>`. A behaviour that a written rule asks for ends as `NOT A BUG` |
| `/ship` | commit, push and pull request, with a question at each step. `--yes`, `--no-pr`, `--cleanup` |
| `/catchup` | where this branch stands, after a break. `/catchup handoff` leaves the note before you stop |
| `/execute-plan <file>` | build a saved plan, then check it. `--latest`, `--plan-id`, `--dry-run`, `--no-verify`, `--allow-dirty` |
| `/verify-plan <file>` | compare the code with a saved plan. Read-only |

In a workspace of several repos: `/project-map` (which repo holds what), `/cross-repo-task` (one feature over several repos, the contract first), `/sync-contract` (which screens an API change touches), `/migration-workspace-status` and `/migration-doctor` (the migration ledgers together).

### Delivery track

| Command | Purpose |
|---|---|
| `/add-feature <description \| specs/<file> \| Spec-ID>` | build a feature in any stack: understand it, plan, test first, code, one review |

One file per feature, as for a card ([`/task`](#task)). `--plan` stops at the plan, `--yes` skips the approval of the plan but never a question, `--lane=<lane>` names the stack, `--test=<level>` sets how much is tested. It ends as `COMPLETE`, `INCOMPLETE`, `BLOCKED` (the request contradicts a test or a spec) or `NEEDS_INPUT`, and a person merges.

The longer run, with a locked contract, stops for a person and an independent check, opens only on `--path=full`, `--tier=T<n> --reason="…"` or `--resume=<run-id>`: [`FEATURE-LIFECYCLE.md`](FEATURE-LIFECYCLE.md).

`/add-feature.backend`, `/add-feature.frontend` and `/add-feature.mobile` are the same command with the lane already chosen.

The `feature-requirements` skill answers "is this ready to build?" before any code: requirements, acceptance criteria, risk and edge cases.

### Backend track

| Command | Purpose |
|---|---|
| `/add-endpoint <module> <METHOD> <path>` | a route, webhook or queue handler in a module that exists |
| `/add-module <name>` | a new module with its own table |
| `/endpoint-test [METHOD /path]` | call a route on the local server and compare the answer with the code |
| `/log-tail [filter]` | the local server's logs |
| `/trace-flow <route \| event \| job>` | follow a flow from entry to answer, a file and line at each step |
| `/analyze-module <name>` | everything about one module before you change it. Read-only |
| `/refactor [<scope>]` | restructure; clients see no difference |
| `/backend-audit`, `/backend-fix` | validation, errors, HTTP answers, money and dates on the wire, jobs, states |

### Frontend track

| Command | Purpose |
|---|---|
| `/add-page <route>` | a page with its view, state, service, types, translations and tests |
| `/add-component <name>` | a shared component with typed props and tests |
| `/add-crud-page <entity>` | list, create, edit and delete for one entity |
| `/setup-storybook [app-dir]` | Storybook with a story per shared component |
| `/refactor [<scope>]` | restructure; the screen stays the same |
| `/frontend-audit`, `/frontend-fix` | what real users would hit |
| `/a11y-audit`, `/i18n-audit` | the same audit, accessibility or translations only |

### UI-UX track

Start from what you can already say. The full map is in [`ui-sweep.md`](../templates/packs/ui-ux/commands/ui-sweep.md).

| You can say | Command | Writes code |
|---|---|---|
| "I want a design to look at first" | `/design-first <scope>` | no |
| "What is wrong here? Change nothing" | `/design-review [path \| screenshot]` | no |
| "What is broken on every route, in a real browser?" | `/ui-crawl [<scope>]` | no |
| "The crawl found the same fault a thousand times" | `/ui-crawl-fix [<class>]` | yes |
| "Measure the whole project and fix it in stages" | `/ui-sweep [<phase>]` | yes |
| "Go through every page and don't ask me" | `/ui-audit [<scope>]` | yes |
| "Same layout, better finish" | `/enhance-ui <what>` | yes |
| "The layout is wrong" | `/redesign <what>` | yes |
| "Our whole look is the problem", "make it impress" | `/art-direct <scope>` | yes |
| "One more theme beside ours" | `/add-theme-variant <name>` | yes |
| "Give me that site, with its real files" | `/grab-site <url>` | new folder |
| "Give me that site's design system, without its brand" | `/clone-design <url-or-image>` | new folder |

What to know before you call them:

- **`/enhance-ui`** decides where the change belongs (token, shared component or this page), then shows three variants. Flags: `--direction`, `--scope`, `--auto-extract`, `--dry-detect`, `--skip-cleanup`, `--skip-iterate`, `--re-detect-only`, `--yes`, `--plan`.
- **`/redesign`** proposes, waits for your approval, then rebuilds the screen with your own components. Every feature is counted before and after, and the new picture must beat the old one. Flags: `--direction`, `--canvas` (see it drawn first), `--from-canvas=<path>`, `--max-refine` (3), `--yes` (the approval stays), `--plan`.
- **`/art-direct`** invents three directions, scores them, and builds the one you approve. `--evolve` keeps the brand (default), `--reimagine` leaves it, `--studio` takes one idea deep with an independent critic. Also `--direction`, `--surfaces`, `--canvas`, `--render`, `--no-render`, `--yes`, `--plan`.
- **`/add-theme-variant`** only adds files in the new theme. Without `--reimagine` you get the same layout in another palette. Also `--name`, `--skin`, `--plan`.
- **`/ui-audit`** never asks. It scores every view from its picture and rebuilds what is below the bar, one commit per surface. Flags: `--scope`, `--tier=V0..V3`, `--reimagine`, `--first-run`, `--re-scan`, `--max-parallel` (5), `--plan`. Files: `ai/ui-audit/`.
- **`/ui-sweep`** runs eight detectors and stops between phases. Flags: `--first-run`, `--scope`, `--detector`, `--breakpoints`, `--with-iterate`, `--baseline-only`, `--report-only`, `--allow-dirty`, `--plan`. Files: `ai/ui-sweep/`.
- **`/ui-crawl`** needs a running app and a test account in `tests/crawl/.env`. Flags: `--smoke`, `--filter`, `--full-matrix`, `--skip-interactions`, `--refresh-inventory`, `--workers` (3), `--no-dark`, `--no-rtl`. **`/ui-crawl-fix`** closes five classes: `button-name`, `label`, `unsanitized-html`, `translations`, `raw-component`; `--module`, `--safe-only`, `--verify`, `--dry-run`, `--plan`, `--no-commit`.
- **`/grab-site`** obeys `robots.txt`, names itself honestly and stops at a wall; nothing that needs JavaScript works in the copy. Flags: `--pages`, `--max-assets` (800), `--delay` (1.0), `--plan`.
- **`/clone-design`** replaces the logo, names and photos on purpose. Flags: `--pages`, `--all-routes`, `--sections-only`, `--fidelity` (90), `--max-refine` (3), `--adopt=<tokens|pages|project>`, `--plan`.

Someone else must approve the look? The `design-canvas` skill draws the proposal and writes no product code.

### Code-quality track

| Command | Purpose |
|---|---|
| `/review-changes [<base>] [--full]` | review the pending diff and run its tests: `APPROVE`, `REQUEST_CHANGES` or `BLOCK`. One reviewer, more for screens, money, permissions and schema; `--full` sends the whole panel. A reviewer that is not installed is `UNREVIEWED`, and the review is incomplete. Read-only |
| `/pre-commit` | the gate on staged files, just before `git commit`. Edits nothing |
| `/simplify [path]` | make changed code smaller. Never adds a symbol, and lines may not grow |
| `/check-health` | the weekly pulse of the code: red, amber or green per area |
| `/find-module <name>` | where something lives |
| `/refactor [<scope>]` | for shared code and repos with no stack pack |
| `/quality-audit`, `/quality-fix` | hidden failures, wrong logic, type lies, dead code, drifted copies |

### Database track

| Command | Purpose |
|---|---|
| `/add-migration` | a reversible migration in the repo's own shape, rehearsed |
| `/migration-review [file \| recent]` | will it lock, lose data or break the running release? |
| `/optimize-query <endpoint \| sql>` | one slow query, measured before and after |
| `/db-audit [--live <dev\|staging>]`, `/db-fix` | schema, queries, transactions, connections |

### Testing track

| Command | Purpose |
|---|---|
| `/run-tests [<scope>]` | run them and report what the runner printed. The whole suite only with `--all` |
| `/add-test [target] [--review]` | tests for code that exists, each shown to fail when the code breaks |
| `/tdd [feature]` | one behaviour at a time, the test first |
| `/flaky-test-hunt [pattern]` | find why a test fails now and then, and remove the cause |
| `/tester [<cards, area or all>]` | hire testers for a round: several people at once use the running product with no script, for 40 minutes, and hand back one ranked list. It goes on where the last round stopped |
| `/walk-scenarios <flow>` | what can go wrong in one flow, and what no test covers. Writes nothing |
| `/test-audit`, `/test-fix` | tests that never run, cannot fail or hide a failure |

### Security track

| Command | Purpose |
|---|---|
| `/security-audit [base]` | every file against every class, then a verdict. `--working-tree` for uncommitted work |
| `/security-fix` | close findings, each with an attack test that fails first |
| `/security-live-scan` | outside check of a running site you own. It asks you to confirm the hosts. You type it yourself |
| `/threat-model <feature>` | what could go wrong, before you build |
| `/secret-scan` | leaked keys in the code and in git history |
| `/dependency-vuln-check` | known faults, licences and abandoned packages |

### Performance track

| Command | Purpose |
|---|---|
| `/profile-perf <endpoint \| page \| job \| flow>` | one slow thing, cause unknown |
| `/perf-audit [base-branch \| path \| endpoint]`, `/perf-fix` | the whole repo, a folder or a diff |
| `/bundle-perf [routes \| --changed]` | why a web page loads slowly |

### Observability track

| Command | Purpose |
|---|---|
| `/add-telemetry <feature>` | logs, metrics, traces, an alert and a runbook for one feature |
| `/add-metrics`, `/add-tracing`, `/add-slo`, `/alert-design` | one signal at a time |
| `/triage-errors [--since=24h]` | what broke today: new, back or growing, a card for each |
| `/investigate-incident "<symptom>"` | why it broke, once it is stable |
| `/postmortem` | timeline, causes, actions with an owner and a date |
| `/obs-audit`, `/obs-fix` | the signals people on call will miss |

### Distributed-systems track

| Command | Purpose |
|---|---|
| `/design-system <feature>` | service boundaries, data ownership, failure modes |
| `/add-event-handler` | a handler that is safe to repeat, retried and watched |
| `/add-saga` | a transaction over several services, with its undo steps |
| `/audit-distributed-tx --live=<source=target>` | stuck sagas and dead-letter depth on live sources |
| `/ds-audit`, `/ds-fix` | queues, outbox, retries, locks, cron, workflows |

### DevOps track

| Command | Purpose |
|---|---|
| `/dockerize` | Dockerfile, ignore file and optional compose |
| `/add-ci [platform] [--no-security]` | a CI workflow |
| `/deploy-stage` | deploy to staging, watch it, rehearse the way back. You type it yourself |
| `/release --run=<run-id> [--execute]` | a production release in steps. It only plans until `--execute`, reads your project's own release rule first, and asks before each step. You type it yourself |
| `/rollback-deploy [--env=<name>] [--to=<version>]` | go back to a deploy that was healthy. You type it yourself |
| `/devops-audit`, `/devops-fix` | pipelines, images, compose files, releases |

### Infrastructure track

| Command | Purpose |
|---|---|
| `/infra-audit`, `/infra-fix` | infrastructure code, recovery, clusters, DNS, network |
| `/k8s-generate <service>` | Kubernetes manifests |
| `/provision-tier` | the infrastructure code of a new environment, copied from the closest one. It writes files and never applies them. You type it yourself |
| `/audit-iam` | permissions wider than they need to be |
| `/cost-audit` | cloud resources that are idle, too large or forgotten |

### FinOps track

| Command | Purpose |
|---|---|
| `/cost-review [--export=<path>]` | what drives the bill. Read-only |
| `/cost-guardrails [--from-audit <report>]` | fix cost findings, or install limits |
| `/cost-model [<unit>]` | the cost of one order, user or tenant |
| `/audit-cost-attribution` | who owns each part of the spend |

### Business track

| Command | Purpose |
|---|---|
| `/analyze-task "<idea>" [--to-board]` | user stories and a spec from a rough idea, checked against today's rules |
| `/expand-task "<brief>" [--to-board]` | one line into a full task |
| `/suggest-features`, `/suggest-metrics [--funnel=<flow>]` | what to build next, what to measure |
| `/audit-business [<feature>] [--whole-repo] [--live=<url>]`, `/business-fix` | money rules, broken books, stuck states, actions nobody can undo |

### Product track

| Command | Purpose |
|---|---|
| `/frame-problem` | who has the problem and what proves it, before a solution |
| `/define-success` | the numbers that say it worked or did harm; `--readout <slug>` reads them later |
| `/synthesize-research` | interviews and tickets into findings with sources |
| `/to-questionnaire` | the decisions only someone else can make, as questions |
| `/triage-support <message>` | one customer message: a bug, a setting, a how-to or a request. Drafts the reply, never sends it |
| `/audit-requirements`, `/product-fix` | half-built features, tracking and plan rights that disagree |

### Documentation track

| Command | Purpose |
|---|---|
| `/doc-refresh [base]` | update the docs a change touched. `--audit` reads only, `--from-audit=<report>` fixes, `--user` writes help for the product's users |
| `/add-adr [title]` | record a decision where the project keeps them |
| `/add-runbook <name>` | an operational guide with a check after each step |

### Learning track

| Command | Purpose |
|---|---|
| `/learn-from-task`, `/eval`, `/recall` | [save, test and look up what was learned](#learn-from-task-eval-recall) |
| `/promote-pattern <name>`, `/promote-decision [id]` | make a proven entry a formal pattern or ADR |
| `/detect-drift [path]` | the code against its written conventions |
| `/audit-knowledge` | rules and docs that are stale, contradict each other or never load |
| `/refresh-knowledge` | rebuild the profile from the code, or fix that audit's findings |

### Mobile track

| Command | Purpose |
|---|---|
| `/add-screen` | route, screen, navigation, state, translations, tests |
| `/optimize-bundle` | app size and cold start |
| `/refactor [<scope>]` | restructure; navigation and lifecycle stay the same |
| `/mobile-audit [--device=<name>]`, `/mobile-fix` | lifecycle, access, speed, offline, store rules |

### Data-engineering track

| Command | Purpose |
|---|---|
| `/add-data-model <name>` | a warehouse model with its grain and its checks |
| `/audit-data-model`, `/audit-data-quality`, `/data-fix` | grain, joins, history, freshness |
| `/backfill-plan <model>` | a safe reprocess, planned and not run |

### AI-engineering track

| Command | Purpose |
|---|---|
| `/add-ai-feature` | a feature built on a language model, with the evals that guard it |
| `/add-eval-set <feature>` | evals for one that has none |
| `/ai-audit` | every model call in the repo. Read-only |

### Algorithms track

| Command | Purpose |
|---|---|
| `/analyze-complexity [<path>]` | what gets slow as data grows. Read-only |
| `/design-algorithm "<problem>"` | an algorithm for your scale, proved and tested |

### Migration track

Moving V1 to V2. V1 decides behaviour, V2 decides structure. `/migrate` does it all; these give control phase by phase.

| Command | Purpose |
|---|---|
| `/migration-scan` | compare both codebases, build `ai/migration/ledger.md`; every row starts unverified |
| `/migration-plan` | group the rows into phases |
| `/migration-phase <N>` | do one phase. `--audit-only` stops before porting, `--chain` runs after the ADRs are accepted |
| `/migration-fast <N>` | the same phase, side by side and unattended |
| `/draft-phase-adrs <N>` | one ADR per open decision, so you answer once |
| `/migration-gate <N>` | is the phase really finished? |
| `/migration-final` | the last sweep and the plan to retire V1 |
| `/find-and-fix <feature>` | port one plain feature, or close the findings of `/compare-v1` (`--from-audit=<report>`) |
| `/port-feature <feature>` | the full chain for a risky one: money, permission, stored data, another repo |
| `/compare-v1 [<feature>]` | what differs today. Read-only |
| `/migration-recheck <what>` | check one area again and fix it, with no plan needed |
| `/migration-sync` | bring over what changed in V1 since the last time |
| `/migration-status`, `/migration-replan`, `/migration-rollback <N>` | where it stands, plan again, undo a phase |
| `/migration-park <id>`, `/migration-unpark <id>`, `/migration-deprecate <id>`, `/migration-promote-tier <id> <tier>` | set aside, bring back, never port, change its weight |
| `/cross-repo-task` | track what waits for another repo |

### Align track

Added with `--include=align`. `/align` does it all; these give control phase by phase.

| Command | Purpose |
|---|---|
| `/align-scan` | every broken convention, each with the line that declares it. Read-only |
| `/align-plan` | phases of at most 12 rows |
| `/align-phase <N>` or `/align-fast <N>` | do a phase row by row, or unattended |
| `/align-gate <N>`, `/align-final` | check a phase, check everything |
| `/align-recheck <what>` | one area, with no plan needed |
| `/align-status`, `/align-replan`, `/align-rollback <N>` | where it stands, plan again, undo a phase |
| `/align-park <id>`, `/align-unpark <id>`, `/align-promote-tier <id> <tier>` | set aside, bring back, change its weight |

### Additional track commands

When setup finds a domain such as payments, webhooks, tenants or search in your code, it adds small commands for it (**/replay-charge**, **/simulate-webhook**, **/tenant-leak-audit** …). They are listed in [`CHEATSHEET.md`](CHEATSHEET.md#domain-commands--materialized-when-the-domain-is-detected).

---

## Improve a whole project

One command, one ask, over a scope or the whole repo. All keep a ledger, so a long job can stop and go on another day:

`--status` · `--resume` · `--reset <area>` · `--refresh` · `--re-audit` · `--ignore-ledger` · `--restart` · `--surface-blockers`

`/refactor` takes only `--status` and `--resume` of these. Which one do I need?

| The problem | Command |
|---|---|
| The project has a rule and the code breaks it | `/align` |
| The structure itself is wrong, or it is slow | `/optimize` |
| One file or function needs a new shape | `/refactor` |
| It works, but looks or reads unfinished | `/polish` |
| Ten tables, ten different tables | `/unify-surfaces` |
| I don't know; rank everything | `/audit` |
| A package is old | `/upgrade-dep` |
| The old system must become the new one | `/migrate` |

### `/align`

Applies a convention **the project already declares**: a lint rule, a line in `ai/conventions.md`, an ADR, a token, a named wrapper. With no declared rule there is nothing to enforce. Needs the align pack (`/setup-project --include=align`).

```
/align the orders module [--focus=<AL ids>] [--from-audit <report>] [--plan] [--dry-run]
```

It scans read-only against the classes AL-01 to AL-34, then fixes row by row, one commit each, and proves each fix: the result is equal, or a person approved the visible change, or a behaviour test failed first. Rows that belong to another pack are printed with the command that owns them. Also `--exclude`, `--allow-dirty`, `--max-parallel` (5), `--strict`, `--quiet`, `--no-boot-check`. Files: the report `ai/audits/<date>-align.md`, and `ai/align/`.

### `/optimize`

Structure first, always. It shows decision cards and **you pick**; then it records today's behaviour, changes the code one commit per finding, and compares the behaviour. A speed claim needs a measurement before and after.

```
/optimize the dashboard [--focus=performance] [--plan] [--dry-run]
```

Also `--exclude`, `--max-parallel` (5), `--allow-dirty`, `--strict`, `--quiet`, `--no-boot-check`. Files: `ai/optimize/` (`_architecture-decisions.md`, `decisions.md`, `progress.md`, `final-report.md`).

### `/refactor`

One named file, module or symbol; the behaviour stays the same. With no target it takes your current git changes. Ten moves and no others: extract a method, a class or a parameter object, flatten a condition, move to a module, name a constant, replace a temp with a query, replace a loop with a pipeline, rename, encapsulate.

```
/refactor src/orders/service.ts [--dry-run] [--plan] [--status] [--resume] [--allow-dirty]
```

Where the backend, frontend, mobile or code-quality pack is installed, the project's own `/refactor` adds that stack's rules.

### `/polish`

Finishes what works: screens, an API, a data layer or an app, whichever the project is.

```
/polish the dashboard --direction="cleaner padding, stronger main button"
```

It asks first when a base is missing (tokens, an error envelope), and stops on a breaking API change or a migration that cannot be undone. Flags: `--direction`, `--focus`, `--plan`, `--dry-run`, `--stack`, `--no-iterate`, `--max-parallel` (4), `--exclude`, `--allow-dirty`. For one screen, `/enhance-ui` is closer.

### `/audit`

Architecture, code quality, security, database, speed, scale, infrastructure and observability in one ranked list, P0 to P4, judged against a load target. It reads every file whole first, then puts the questions of each installed pack's audit, and tries to disprove each finding. A large repo is split by files among at most four helpers.

```
/audit [<scope>]                         # report, then fix
/audit --plan-only                       # the ranked plan, no fix
/audit --assess                          # a written assessment, no fix
/audit --target-rps=500 --target-p95=150
```

- **Only a typed `/audit` goes on to fix.** Asked for in plain words, or through `/do`, it stops after the report and asks.
- The target is your flag, else the project's SLO, else twice the measured load, else 100 requests a second at 200 ms p95.
- `--focus=arch,quality,security,db,perf,scale,infra,obs` narrows it. Also `--surface`, `--concern`, `--target-vitals`, `--target-cold-start`, `--target-startup`, `--target-bundle`, `--skip-p4`, `--strict`, `--max-parallel`, `--exclude`, `--no-boot-check`, `--allow-dirty`, `--dry-run`, `--quiet`.
- Files: `ai/audit/{findings,plan,assessment,final-report}.md`.

For one axis, use the pack's own audit (`/security-audit`, `/db-audit`, `/perf-audit` …). `/check-health` is the short weekly pulse.

### `/unify-surfaces`

Makes every surface of one kind use one shared component. Seven kinds, in this order: buttons, headers, tabs, forms, tables, filters, validation. Frontend and mobile only.

```
/unify-surfaces --surfaces=tables,filters
/unify-surfaces --canonical=tables=src/shared/DataTable.tsx
```

It lists every place, picks or extends the shared one, and moves all of them in one commit per kind. Validation covers the rules, how an error is shown and how a server error reaches its field. Also `--keep-ad-hoc`, `--exclude-consumer`, `--validation-library`, `--no-iterate`, `--dry-run`, `--max-parallel` (3), `--exclude`, `--allow-dirty`. File: `ai/unify-surfaces/final-report.md`.

### `/upgrade-dep`

Upgrades one dependency, framework or runtime, in any language, and proves nothing broke.

```
/upgrade-dep react@19
/upgrade-dep node@22 --runtime
/upgrade-dep --all --max-class=patch
```

It needs the vendor's guide and a green check **before** it edits. Two majors never travel in one run, and a major or a runtime asks for your decision. The official codemod gets its own commit. A runtime moves everywhere together: CI, image, engines and deploy.

Flags: `--all` (with `--max-class=patch|minor|major-lib`, default minor), `--security`, `--runtime`, `--stay-on-major`, `--ecosystem=<name>`, `--oracle=<command>`, `--no-codemod`, `--no-guide`, `--allow-prerelease`, `--relock`, `--allow-dirty`, `--dry-run`.

### `/migrate`

Ports V1 to V2, whole or one area. V1 decides the behaviour, V2 the structure. From the migration pack; you type it yourself.

```
/migrate the orders module [--plan] [--dry-run] [--max-parallel=<N>] [--exclude=<scope>]
```

While V1 still changes, `/migration-sync` brings over what is new. For control phase by phase: [Migration track](#migration-track).

---

## `--plan`: write a plan, build later

Many commands accept `--plan`: they read and think, write `.claude/plans/<command>-<slug>-<time>.md`, and stop before any code. A person, another tool or `/execute-plan` can build it.

```
/add-feature subscription billing --plan
/execute-plan .claude/plans/add-feature-subscription-billing-<time>.md
/verify-plan  .claude/plans/add-feature-subscription-billing-<time>.md
```

`/execute-plan` runs `/verify-plan` at its end; run it yourself when another tool did the work. Which commands take the flag, and what a plan holds: [`plan-flag.md`](../templates/snippets/plan-flag.md).

---

## Common workflows

### A new project

```
/scaffold-project "<idea>"      # a running app
/setup-project --create         # its setup
/add-feature <the first feature>
```

### An existing project

```
/setup-project                  # reads the code, shows a plan, waits
/setup-project --refine         # later, if the result reads as generic
```

### After Refract changed

```
/setup-project --diff           # how far behind
/setup-project --refresh        # backs up first, keeps what it knew
/setup-project-health
```

### Every week or two of cards

```
/review-workflow
```

### From an idea to production

```
/analyze-task "<idea>" --to-board   # stories on the board
/task refine                        # the open questions, before any code
/task <card>                        # built, reviewed, a pull request
/merge-to <branch>                  # joined and checked together
/release --run=<run-id>             # or your project's own release
```

You review, merge and release. No command does that alone.

### V1 to V2

```
/setup-project --include=migration
/migrate
```

Or phase by phase, when each step needs your eye:

```
/migration-scan
/migration-plan
/migration-phase 1 --audit-only     # what differs
/draft-phase-adrs 1                 # you accept the decisions once
/migration-phase 1 --chain
/migration-gate 1                   # then phase 2 …
/migration-final
```

Behaviour is proved by a parity test before a row is done, and a behaviour you change on purpose needs an ADR.

### Codebase alignment — enforce the conventions you already declare

```
/setup-project --include=align
/align                              # or, phase by phase:
/align-scan
/align-plan
/align-fast 1                       # or /align-phase 1 and /align-gate 1
/align-final
```

What counts as a declared convention and how a fix is proved: [`REFERENCE.md`](REFERENCE.md).

---

## Where things live

| What | Path |
|---|---|
| Global commands | `commands/` |
| Packs (commands, agents, skills, rules) | `templates/packs/<pack>/` |
| Domain signals, business domains | `templates/domains/`, `templates/business-domains/` |
| Shared parts and the longer sheets of a command | `templates/snippets/` |
| Setup phases, decision engine, merge rules | `templates/phases/`, `templates/decision-engine.md`, `templates/idempotency.md` |
| Hard rules, thresholds, visibility levels | `templates/governance/` |
| Adapters for other tools | `templates/tool-adapters/<tool>/` |
| Files every project gets | `templates/repo-baseline/` |
| Scripts | `scripts/` |

## See also

- [`README.md`](../README.md): what this is and how to install it.
- [`CHEATSHEET.md`](CHEATSHEET.md): every command and flag, generated.
- [`REFERENCE.md`](REFERENCE.md): how the parts behave together.
- [`FEATURE-LIFECYCLE.md`](FEATURE-LIFECYCLE.md): the long path of a feature.
- [`TASK-PROVIDERS.md`](TASK-PROVIDERS.md): connect your tracker.
- [`RETRIEVAL.md`](RETRIEVAL.md): how search over the packs and the memory works.
