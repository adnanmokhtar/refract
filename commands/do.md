---
description: Route one natural-language request to the right specialized command, then run it. A small change is built here, on a light path. Trigger when work is described without naming a command — 'enhance the sidebar', 'add a refund button', 'fix the order list crash' — or one sentence spans several. Not when the command is already named, not for a prompt artifact (/refine-prompt), nor a tracker URL, key or 'next' (/task).
compatibility: Requires commands installed by /setup-project.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Skill, Task]
---

# /do <description>  ·  /do --route-only <description>

## 1. Decide

1. `--route-only` → § 5. `card=` in the call → § 4 *From `/task`*. No description, or no commands installed (print `/setup-project --include=<pack>`) → stop.
2. Read the ask's meaning, not keywords: action, thing, stack (`.claude/_extracted-codebase.md`, else `codebase-profile.md`). Two independent asks → § 4 *Several asks*.
3. Find its row in § 2. No row → match it against what is installed:
   `find -L .claude/commands ~/.claude/commands .claude/skills -name '*.md' -exec grep -HE '^(description|disable-model-invocation):' {} + | cut -c1-300`
4. A **Build** row → § 3, installed or not. Any other → § 4.

- **Sure:** say the route, go:

```
/do enhance the sidebar with cleaner padding
→ built here (small)
```

- **Target or stack unclear:** one question, numbered, with `cancel`, before work ([`ask-policy.md`](../templates/snippets/ask-policy.md) § 4).
- **Nothing fits:** stop. List the nearest commands, suggest one, log the gap in `ai/dynamic/learned-patterns.md`. Never invent a command.
- **Two rows both match one ask:** decide by what has to change, never by the noun. *"Some pages use the shared PageHeader, some roll their own"*: all move onto one, `/unify-surfaces`. *"Our buttons ignore the spacing tokens"*: the token exists, no wrapper changes, `/align`. Ask only when that is unsaid.

## 2. The routing table

`(pack)` ships the command. When it is not installed, take the row's fallback, else print `/setup-project --include=<pack>` with the person's words and stop; never a neighbour.

|The ask|Command|
|---|---|
|**Build**||
|a feature or change in an existing app, any stack; wording, docs, a typo|`/add-feature`|
|one endpoint or module copying a named sibling, nothing more|`/add-endpoint`, `/add-module` (backend)|
|broken, crash, error, wrong, regression|`/fix-bug`|
|one screen's colours, padding, spacing|`/enhance-ui` (ui-ux)|
|extract, rename, move, flatten one named file, module or symbol|`/refactor`|
|**Specialist**||
|one screen: redesign, variants, a different look|`/enhance-ui` (ui-ux); a visual alone: skill `design-iterate`|
|one component in isolation|skill `component-playground`|
|a new app, site or service|`/scaffold-project`; still rough: `/refine-prompt` first|
|a new migration|`/add-migration` (database)|
|a named package, framework or runtime changes version; security advisories; all outdated: `--all`|`/upgrade-dep <target>[@<version>]`|
|**Ideas and cards**||
|vague: requirements, user stories, what to build; onto a board: `--to-board`|`/analyze-task` (business), else `/refine-prompt`|
|a one-line ticket made buildable|`/expand-task` (business), else `/refine-prompt`|
|tighten a prompt, idea or spec|`/refine-prompt`|
|what is left, missing or next, where am I: never built, not broken|`/roadmap`|
|a tracker URL, key, `#42`, the next card|`/task <ref>`|
|a report, plan or list turned into cards|`/task add <source>`|
|understand every card and ask first, no code|`/task refine`|
|team status, lead time, what is stuck, failed deploys (one plan: `/roadmap --status`)|`/task status`|
|**Judge (audit, review, check), change nothing**||
|audit or review design, UX, a11y|`/design-review` (ui-ux)|
|security only|`/security-audit`|
|speed only|`/perf-audit` (performance)|
|translations|`/i18n-audit` (frontend)|
|several axes, engineering principles, traffic readiness, hardening|`/audit [--target-rps=<N>]`|
|my changes, a diff before push or merge|`/review-changes`|
|run tests, coverage|`/run-tests` (testing)|
|one named flow's edge cases, walked like a tester|`/walk-scenarios` (testing); repo-wide `/audit-business` (business); one call path `/trace-flow` (backend)|
|inventory of V1 against V2; of drift|`/migration-scan` (migration); `/align-scan` (align)|
|is my Claude setup stale|`/setup-project-health`|
|production errors to read; an incident in progress|`/triage-errors`; `/investigate-incident` (observability)|
|one customer message; many, for themes|`/triage-support`; `/synthesize-research` (product), else a defect is `/fix-bug`|
|did a change work, by its success definition|`/define-success --readout <slug>` (product)|
|**Many places**||
|every table, form, header, tab, filter, button or validation goes behind ONE shared implementation, new or existing|`/unify-surfaces --surfaces=<list>`|
|an API surface lacks one envelope, error shape, field case, pagination, log field or metric name|`/polish`|
|polish, enhance, improve a page, module or app: a finish it lacks|`/polish`|
|a rule, token, naming, layer or helper the project already has, applied where it drifted; mixed patterns, duplicates, "some X, some Y"|`/align`; one page, module or file: `/align-recheck` (align)|
|optimize, clean up, code quality across areas|`/optimize`|
|port one feature from V1|`/migration-recheck` (migration)|
|**Ship and run**||
|commit, push, open a PR|`/ship`|
|catch me up; write a handoff|`/catchup [handoff]`|
|run a plan file; check the build against it|`/execute-plan`; `/verify-plan <file>`|
|help pages or release news for users; for developers, no flag|`/doc-refresh --user[=<feature\|release>]` (documentation)|
|**Level D: printed, never run (§ 4)**||
|deploy to staging or preview; release to production, canary, ramp a flag; roll back|`/deploy-stage`; `/release`; `/rollback-deploy` (devops)|
|merge PRs into a shared branch|`/merge-to <target> [<PRs>]`|
|a new environment or tier|`/provision-tier <tier>` (infrastructure)|
|scan a live site or API|`/security-live-scan` (security)|
|port all of V1; one risky V1 feature with its full chain; take V1's new commits|`/migrate`; `/port-feature`; `/migration-sync` (migration)|
|a migration phase or feature: run, fast, rollback, park, unpark, deprecate, promote|`/migration-<that>` (migration)|
|another AI CLI is named to do it|`/delegate "<task>" --to=<cli>`|
|set up or refresh Claude here; support or re-sync other AI tools|`/setup-project`; `/setup-project-adapters`|
|**Ask one question** (first is likeliest)||
|"clean up", scope unclear|`/optimize`; one named target `/refactor`; narrow drift `/align-recheck` (align); one screen's look `/enhance-ui` (ui-ux)|
|"pre-launch sweep", no axis|hardening `/audit`; finish `/polish`; missing features `/roadmap`|
|"consistent", "unify", what changes unclear|drift `/align`; one surface type `/unify-surfaces`; architecture `/optimize`; scale `/audit`|
|"upgrade", nothing named|`/upgrade-dep`; everything `--all`; dated code `/optimize`|

## 3. Build it here

The path of [`task.md`](task.md) § 2–5, in the chat, no file. **Size is what the change reaches in the code:**

- **line** (a text, a colour, a clear condition): do it, try it; no plan or reviewer.
- **small** (one known place): a plan of a few lines.
- **medium** (one feature in several places): list first what must be true, and every place, role and second action.
- **large** (a system, a rule that meets many others, a new way to move money, grant access or rewrite stored data): § 4. Its human gates stay.

1. Name the thing ("X is a kind of Y"); search for every place Y appears. Decide technical gaps; ask business ones no rule settles, together.
2. Say size and plan, go on. T3 from § 4's script: is it `large`? Wait only when `askPolicy.plan` is `approve`. Never on the default branch: cut one.
3. Test first, failing for the reason asked (a refactor's passes before and after); then the least code, as siblings do. A bug: check the siblings too.
4. Once, at the end: type check, lint, touched tests (`.claude/testing.json` `card`). Try it as its user; open a changed screen.
5. One review, by those `card-file.py team` names, with the ask, diff and results. Small: a changed money figure, permission or database shape goes to its specialist alone (`domain-model-auditor`, `security-auditor`, `schema-reviewer`); nothing sensitive: read your own diff again. Medium: `code-reviewer` too. Fix, check again; medium: one look at the fixes. No reviewer installed: report `UNREVIEWED`, never grade yourself.
6. Report what changed, ran and waits. A push, merge, release or database change is the person's. It grew: take the next size, redo nothing.

## 4. Dispatch

Use the Skill tool, with the person's words verbatim, `--ask` too.
A test word («جاهز», «من غير تيست», «تيست كامل») is not intent: pass it as `--test=<level>`, or follow it in § 3 ([`test-level.md`](../templates/snippets/test-level.md)). Log every ask in `ai/_history.md`: `<iso> /do "<description>" → /<command>`, or `→ built here (<size>)`. If the command halts, show why and both routes.

A feature or a bug first gets its predicted tier, printed with its trigger; T3 means human gates:
`python3 .claude/scripts/risk-tier.py --request="<the ask, verbatim>" --json` (absent: `predicted tier: unknown`, go on).

### Several asks

More than three → ask which comes first. Always confirm the commands and their order (structure before finish). Each gets its own clause, verbatim, and starts only after the last succeeded. Report a half with no command.

### Variants

`/add-feature` is always the bare one; if it lacks `pack: delivery`, print `/setup-project --refresh` and stop. Another name in `.claude/_command-variants.md`: `/<name>.<pack>` for the ask's stack, else the bare one if its description fits; stack unsaid → ask.

### Level D

A person types these (`disable-model-invocation: true`). Print `Routed to: /<command> (level D: you type it). Type: /<command> <their words>` and stop. Never run it, its scripts, or a "safe part". Run another half only if independent.

`/deploy-stage`· `/release`· `/rollback-deploy`· `/provision-tier`· `/security-live-scan`· `/migrate`· `/port-feature`· `/migration-fast`· `/migration-phase`· `/migration-sync`
`/migration-rollback`· `/migration-park`· `/migration-unpark`· `/migration-deprecate`· `/migration-promote-tier`· `/delegate`· `/merge-to`· `/setup-project`· `/setup-project-adapters`

### From `/task`

Pass every field (`card=`, `brief=`, `record=`, `drain=`, `--resume=`) and the description unchanged, with the Skill tool — never build the card here. The routed command writes the record ([`card-run-record.md`](../templates/snippets/card-run-record.md)). A card spanning several commands is refused, not split.

## 5. `--route-only`

Print one line, stop: no build, dispatch, question, log.

```
ROUTE /<command> <T0|T1|T2|T3|->
```

The row's command, even when § 3 would build it, it is level D or not installed, or a question is due (the likeliest). The tier is the script's for `/add-feature`, `/add-endpoint`, `/add-module`, `/add-migration` and `/fix-bug`; others print `-`.
