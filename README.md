<div align="center">

# Refract

**Write your AI coding setup once. Run it in every tool.**

Refract is a portable engineering brain for AI coding agents. You maintain one source of truth —
commands, agents, rules, and 24 role-based knowledge packs — and it compiles itself into the
native format of every AI coding tool on your machine.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Tools](https://img.shields.io/badge/tools-12-blue.svg)](#supported-tools)
[![Packs](https://img.shields.io/badge/packs-24-blueviolet.svg)](#whats-inside)
[![Commands](https://img.shields.io/badge/commands-188-orange.svg)](#the-commands)
[![quality-gates](https://github.com/adnanmokhtar/refract/actions/workflows/quality-gates.yml/badge.svg)](https://github.com/adnanmokhtar/refract/actions/workflows/quality-gates.yml)

<img src="assets/demo.gif" width="800" alt="Terminal recording: sync-to-global.sh installs one repo into six AI coding tools, then the same /audit command is shown in the native format of Claude Code, Gemini CLI, Kimi and OpenCode">

</div>

---

## What goes wrong when you code with an agent

Five failure modes, and the command that exists for each. If none of these are familiar, you
probably don't need this.

### "It reinvented something we already have."

You have a `Button`. The agent writes a new one. You have a design token for that grey. It hardcodes
`#6b7280`. You have an error boundary. It writes a `catch {}` that swallows the error silently.

Nothing is *broken*, so nothing fails CI — the codebase just gets a little less coherent every week.

**→ `/align`** finds where the code drifted from conventions the project already has, and snaps it
back. It is deliberately not allowed to invent new conventions; that is a different job.

### "Something's wrong with this codebase, but I don't know what."

Is it the architecture? The queries? A missing index? An auth hole? Bundle size? You would have to
run five different audits and then decide which findings actually matter.

**→ `/audit`** scans eight axes in one pass — architecture, SOLID, security, database and runtime
performance, scalability, infrastructure, observability — then ranks everything by
*impact at your target scale × blast radius × fix cost*, so you fix the five that matter instead of
the ninety that don't.

### "This project is 70% finished and I've lost the map."

Half-wired features. Functions that `return null // TODO`. A settings page that saves to nothing. A
create flow with no delete. You know there is work left; you cannot see its shape.

**→ `/roadmap`** runs six detectors — stubs, dangling wires, feature asymmetry, spec delta, domain
table-stakes and dead-end flows —, then orders what is left into dependency-aware phases. It is
read-only until you ask it to build.

### "The agent has no taste, and no memory of ours."

Every session starts from zero. It does not know your layering rules, why you chose that queue, or
which module is load-bearing.

**→ `/setup-project`** reads the codebase and writes that knowledge down — conventions, entities,
architecture, hot paths, past failures — as files the agent loads every session. **24 role-based
packs** supply the expertise (backend, security, database, frontend, ui-ux, and 18 more) rather than
one generic prompt.

### "I set all this up. Then I opened Cursor."

Then Gemini CLI ships something interesting, a teammate swears by OpenCode, and your CI box only has
Aider. Every one of them wants your conventions in its own bespoke format.

So you copy-paste. Then the copies drift. Then you stop maintaining eleven of them.

**→ This is the part no other setup solves.** Refract keeps one source of truth and compiles it into
each tool's native format.

> Don't know which command you want? **`/do "the sidebar feels cramped"`** picks one for you.

## The idea

One repo is the source of truth. A single sync command refracts it into every tool's native
command surface, so `/audit` means the same thing whichever editor you happen to have open.

![How Refract compiles one source of truth into twelve tools: six global-surface tools installed once via sync-to-global.sh, and six per-project tools installed into each repository by /setup-project; below them, the hooks every configured repository installs and the checked /task card chain](assets/architecture.svg)

Two surfaces, because the tools genuinely differ:

- **Global** — tools with a user-level command primitive get the toolkit machine-wide, once.
- **Per-project** — tools with no global primitive (Cursor, Windsurf, Cline, Continue, Copilot,
  Aider) get the same surface installed into each repository at setup time, translated to their
  native shape.

Nothing is invented per tool. Every adapter is a derived projection of the same source.

---

## Quick start

**The install — clone and sync.** This is the real one: it puts the commands *and* the framework
tree they read where every tool can find them.

```bash
# 1. Clone somewhere stable — NOT at ~/.claude/
git clone https://github.com/adnanmokhtar/refract.git ~/Workspace/Projects/refract
cd ~/Workspace/Projects/refract

# 2. Preview what would change (dry run is the default — it writes nothing)
./scripts/sync-to-global.sh

# 3. Apply
./scripts/sync-to-global.sh --apply

# 4. Confirm the install is intact
./scripts/verify-sync.sh
```

Open any AI tool and type `/` — the commands are there. Installed tools are auto-detected; there are
no flags to pass. `--force` replaces stale real files, and `--unlink` cleanly removes everything
Refract owns.

**Just want a look first?** Claude Code can install it as a plugin in one line:

```
/plugin marketplace add adnanmokhtar/refract
/plugin install refract@refract
```

Be aware of what that route is and isn't. Commands arrive namespaced (`/refract:audit`, not
`/audit`), it reaches Claude Code only, and it does **not** install the `templates/` tree that
all seventeen commands cite by path — so the phase-driven ones like `/refract:setup-project` will not
find their phase files. Treat the plugin as
a way to browse and try the light commands; treat the sync above as the install.

[docs/INSTALL.md](docs/INSTALL.md) compares all three routes, with the measured limits of each, and
[assets/terminal-sync.svg](assets/terminal-sync.svg) is a verbatim capture of a real sync run —
taken against a throwaway `HOME`, with its two rendering substitutions declared and a `Reproduce:`
line at the bottom.

> **Claude Code is installed as symlinks**, so editing a file in this repo takes effect
> immediately with no re-sync. The other tools receive generated copies — re-run
> `--apply` after you change a command.
>
> Your `~/.claude/settings.json` and `settings.local.json` are never touched. They stay yours.

---

## The commands

Seventeen global commands. Each takes an optional scope — omit it for the whole project, or pass a
path or a plain-English description of the area you mean.

![The seventeen global commands grouped by intent — /do routes to the rest; create, plan, improve, integrate and maintain groups; plus the --plan handoff to /execute-plan and /verify-plan, and the /task card chain from the routed command to stamped reviews and the card gate](assets/command-map.svg)

| Command | What it does |
|---|---|
| `/do <description>` | **Universal router.** Describe what you want; it picks the right command. The one entry point you actually need to remember. |
| `/setup-project` | **The brain.** Scaffold a new project or analyse and enhance an existing one. Any stack, any shape. |
| `/scaffold-project` | Idea → working repo. Proposes a stack with rationale, runs the official scaffolders, layers architecture + auth + design system, verifies the dev server boots. |
| `/refine-prompt` | Turns a rough one-liner into an execution-ready prompt, then names the exact command to run it. Output only — never executes. |
| `/roadmap` | Phased completion plan for an unfinished project. Six detectors find every missing, stubbed and half-wired feature; `--build` ships one phase per run. |
| `/audit` | Full-stack engineering audit — architecture, SOLID, security, database and runtime performance, scalability, infrastructure, observability. Ranks by impact × blast radius × fix cost, then fixes in parallel waves. |
| `/optimize` | Architectural diagnosis first, tactical sweep second. Fixing the right layer dissolves dozens of downstream findings. |
| `/align` | Convention drift sweep — reinvented wrappers, silent catches, design-token drift, accessibility, i18n. |
| `/refactor` | Behaviour-preserving refactor using a closed vocabulary. No architectural moves, no scope creep. |
| `/polish` | Stack-conditional polish. Frontend → visual hierarchy, spacing, states, motion. Backend → API envelope, errors, pagination, idempotency. Data → schema consistency. Mobile → platform conventions. |
| `/unify-surfaces` | Makes every surface of the same type behave the same — tables, forms, headers, tabs, filters, buttons, validation. Frontend only. |
| `/task <ref>` | Pull one task from Trello, Jira, Linear or GitHub, build it through its routed command, close it against its requirement list — every action on every kind of record, the card's own gaps, the records that already exist, counted — commit that record beside the code, and write status back to the source. |
| `/delegate` | Dispatch one bounded task to a **different** AI CLI (Codex, Cursor, Aider, OpenCode…), then review its diff and commit it yourself. The relay never commits — that stays your call. |
| `/setup-project-adapters` | Re-sync tool adapters for the current repository. |
| `/setup-project-health` | Read-only health report — drift, staleness, budget breaches, missing ADRs. |
| `/upgrade-dep` | Upgrade one dependency, framework or runtime to a named version, with the official guide and codemod, and parity proved against a named oracle. |
| `/merge-to <target> [<PRs>]` | Merge open PRs into the branch you name, after checking what they break together — migration order, conflicts, the tests the incoming diff reaches, an overlap review. Typed by a person only. |

Another 171 commands ship inside the packs and install per-project when their pack is selected.

**Six global commands and 29 pack commands support `--plan`**, which is where this gets economical:
plan on a strong model, execute on a cheap one.

```
/optimize --plan               # writes .claude/plans/<file>.md, then stops before editing
/execute-plan <plan-file>      # implements it (executor sub-agents default to Sonnet)
/verify-plan <plan-file>       # independently audits the result against the plan
```

The plan file is self-contained, so you can also hand it to Cursor, to Aider, or to a colleague.

### A card from the board runs the whole chain, or it stops

A card takes one of three paths, by its size and what it touches
([`card-paths.md`](templates/snippets/card-paths.md)):

| Path | Which cards | What runs |
|---|---|---|
| small | up to 150 changed lines, never money, permissions, the schema or a tenant's data | failing test → code → one reviewer |
| medium | up to 800 lines | short design → failing tests → code → one round of the panel |
| large | above it, or a new system | the whole chain below |

`requirements-check.py --path` names the path before the build, and the closing check computes it again
from the real diff: a card that took a lighter path than it earned does not close. A large card invokes the
routed command (`/add-feature`, `/fix-bug`, `/enhance-ui`, `/refactor` or `/optimize`) through the Skill
tool, and a stale install stops the card before it is moved. Every path keeps a run record beside the
card's brief:

```
/task <card>
  → routed command (Skill tool) → design.md → plan-critic reads it before any code
  → red: the new tests fail first (test-lane.sh record) → build → @verifier's verdict (persist-verdict.sh)
  → code-reviewer, test-reviewer + the reviewer of every area the diff touches
       each reviewer ends with a refract/findings/v1 object
       → persist-review.sh stamps it into ai/runs/<run_id>/reviews/ (Write/Edit there is denied)
  → second reader (fixed prompt) → every finding fixed, decided or asked in review.md
  → requirements-check.py: the record holds, against git and the stamps, or the card stops
  → gh pr create / move to review: card-record-gate.sh checks the record, the list (closureCheck),
       the task file's close and gate-check again, for this session; a PR naming a card with no folder stops
```

More than one card in a call opens a session for each, two at a time; `--here` builds them in this
session one after another, and `"sessionPerCard": false` in `.claude/task-flow.json` makes that the
project's way. A single card is built where you type it.

A step that was skipped fails a check rather than a sentence. The record format is
[`card-run-record.md`](templates/snippets/card-run-record.md).

### When a run stops to ask you

One setting in the project decides it, instead of a line in each command: `askPolicy` in the
tracked `.claude/task-flow.json`.

```json
"askPolicy": { "technical": "decide", "business": "ask", "plan": "approve", "midRun": "park", "report": "end" }
```

- **Technical points are decided by the run** (`technical: decide`) from the project's own rules,
  its structure and best practice. `ask` keeps the person in the loop for them.
- **Business gaps are asked once, at the start**: a rule nothing written settles, money, who may do
  what. Each comes with what the system does today and an example.
- **Nothing stops the run mid-way** (`midRun: park`): a question met during the build holds only the
  piece it changes, and the rest is built. Deleting data, production, money moved, a live
  migration and a one-way door are asked under any policy.
- **At the end, one list** (`report: end`) of every decision the run made on its own, each with why
  and where it is in the code, for you to approve or send back. `task-file.py check --stage=close`
  refuses to close a task while a decision is missing from it. A run with no task file keeps the list
  in `ai/runs/<id>/decisions.md`, and `gate-check.py` G1 `decisions` checks it the same way when the
  run closes. Like every new gate it ships in `shadow` (recorded in `.claude/evidence/`, not printed)
  and moves to `warn`, then `block`, in `.claude/gates.json` once its false-block rate is measured.
- **T3's two human gates, when your rules already decide them** (`tierGates: brief`): a money or
  migration card scores T3, whose H1 and H2 wait for a person; with `brief` the approved brief and
  plan-critic stand in, listed as one `gate` decision. H3 (production, data, money moved, a live
  migration) and H4 (the merge) stay yours under every setting; absent, nothing changes.

No `askPolicy` keeps the old behaviour (ask, wait, approve). `/setup-project` writes the
recommended one only when it creates a project. A refresh or an enhance never sets one: it keeps
yours, and on a project without one its final report says the policy is not set and names the
command that sets it (`task-file.py policy --init --apply`); "ask me" anywhere in a request asks more
for that run only. [templates/snippets/ask-policy.md](templates/snippets/ask-policy.md) is the
whole contract.

---

## Supported tools

| Tool | Surface | Format |
|---|---|---|
| Claude Code | Global — `~/.claude/` | Symlinks (live, no re-sync) |
| Gemini CLI | Global — `~/.gemini/commands/` | `.toml` custom commands |
| OpenCode | Global — `~/.config/opencode/commands/` | Markdown + agent mode |
| Kimi Code | Global — `~/.kimi/skills/` | `SKILL.md` |
| Qwen Code | Global — `~/.qwen/commands/` | Markdown |
| Codex CLI | Global — `~/.agents/skills/` | Open Agent Skills |
| Cursor | Per project | `.cursor/commands/` |
| Windsurf | Per project | `.windsurf/workflows/` |
| Cline | Per project | `.clinerules/workflows/` |
| Continue | Per project | `.continue/prompts/` |
| GitHub Copilot | Per project | `.github/prompts/` |
| Aider | Per project | `CONVENTIONS.md` |

Adapters are version-tracked. Each records the upstream docs it was derived from plus a content
hash, and `scripts/check-tool-versions.sh` flags when a vendor changes its format so a human can
re-verify rather than silently shipping a broken translation.

---

## What's inside

![The twenty-four role-based packs and what each ships — agents, skills, commands and rules per pack](assets/pack-matrix.svg)

| | |
|---|---|
| **24 packs** | Role-based knowledge tracks, not framework tracks |
| **99 agents** | Specialised reviewers and architects |
| **234 skills** | Reusable procedures, as `<name>/SKILL.md` |
| **188 commands** | 17 global + 171 pack-level |
| **35 domains** | auth, payment, multi-tenant, real-time, search, ledger, … |
| **12 adapters** | One per supported tool |
| **162 scripts** | Validators, linters, sync, search and audit tooling |
| **4 overlays** | GDPR · HIPAA · PCI-DSS · SOC 2 |

### The guards that install with it

Setting up a project also installs hooks that run on every edit, every shell command and every
stop. Most are quiet; these can **refuse**, so they are worth knowing before one stops you:

| Guard | Refuses | Turn it off |
|---|---|---|
| `pre-edit-guard` | Edits to `.env`, keys, certs, lockfiles, generated and build output, and to the hooks that run (this project's and `~/.claude/hooks/`, compared by inode, so a symlink, `..` or a case variant reaches them too) | `.claude/.no-pre-edit-guard` |
| `secret-scan` | A write that **introduces** a credential — an API key, a token, a connection string. Removing one is always allowed | `.claude/.no-secret-scan` |
| `guard-destructive` | `rm -rf /`, force-push to a protected branch, `DROP TABLE`, `curl \| sh`, writes to a raw device | `.claude/.no-guard-destructive` |
| `module-boundaries` | An import that crosses a boundary **you declared** in `ai/modules.md` — `orders MUST NOT import from billing`. Silent until you declare one; it never invents a rule | `.claude/.no-module-boundaries` |
| `card-record-gate` | A PR opened (gh run as a command, never gh named in a message, an echo or a grep pattern) in any form an ordinary shell command takes (`gh pr create` by any path, escaped, quoted, wrapped in `bash -c`, split by a `\` continuation, `gh api …/pulls` with fields or POST, GraphQL `createPullRequest`, curl to the REST endpoint, the GitHub MCP tool — not deliberate evasion such as a shell function wrapping gh or a python subprocess), or a move of the card to the review list, for a `/task` card whose run record, requirement list (the project's `closureCheck` when set), task file close or gate-check (a FAIL, or G0 in any mode) does not hold — the stamps must come from this session's own reviewers; a PR whose branch or title prefix (`[KEY-1] …`, `KEY-1: …`) names a card with no record folder — never its body, so a release PR listing cards or a follow-up link passes; a card merged into the base or checked out nowhere is not in progress and not checked | `.claude/.no-card-record-gate` |
| `verify-gate` | The stop, while a blocking gate fails — in the session's checkout **and** in every git worktree the session edited (each edit is recorded by `record-edit`), on uncommitted source and on source this session committed that no gate run verified (commits after the session's first edit there; the last verified HEAD is kept per worktree). A branch's earlier commits never hold a session that made none; the stop after a block (`stop_hook_active`) is let through. A worktree whose tests could not run is reported NOT verified, never passed | `.claude/.no-verify-gate` |

`module-boundaries` is the only guard whose rules you write yourself. Nothing is enforced until
`ai/modules.md` has a `## Module boundaries` section, and the block message always names the file
and line the rule came from, so a refusal is arguable rather than mysterious.

The edit hooks answer in a git worktree exactly as in the main checkout: path-scoped rules, module
boundaries and the blast radius are read from the worktree that holds the edited file
(`.claude/hooks/_edit-root.sh`). An edit made through the shell is not seen by them.

### MCP servers

`/setup-project` works out which MCP servers your stack can actually use — a database server only
when it can identify the engine from evidence, a browser driver only when a frontend is present, a
task provider only when its credentials exist.

On an existing repo it **proposes and writes nothing**. The findings go to
`.claude/_mcp-recommendations.md` for you to act on; `.mcp.json` is yours. `/scaffold-project`,
which is creating the repo, does write them.

An ecosystem it can see but has no server package for is listed under **Unwired** and written
nowhere — a `<TODO: …>` sitting inside `args` is a startup failure disguised as config, so it is
never emitted. When a write does happen it is additive: existing keys are never edited or removed.

`.mcp.json` is Claude Code's format; Cursor (`.cursor/mcp.json`) and VS Code (`.vscode/mcp.json`)
are written alongside it, each with the schema it actually reads — VS Code's root key is `servers`,
not `mcpServers`. Windsurf and Cline keep MCP config per machine rather than per project, so those
are printed for you to paste.

```
refract/
├── commands/                # the 17 global commands
├── templates/
│   ├── repo-baseline/       # copied into every new repository
│   ├── workspace-baseline/  # multi-repo workspaces (dispatcher, cross-repo commands)
│   ├── packs/               # 24 role-based tracks
│   ├── tracks/              # stack-specific scaffolders
│   ├── tool-adapters/       # per-tool translations
│   ├── phases/              # /setup-project's phase files
│   ├── domains/             # business-domain knowledge
│   └── regulatory-overlays/ # compliance overlays
├── benchmarks/              # seeded-defect fixtures + detection-rate harness
├── docs/                    # the manual, the reference, the cheatsheets
├── scripts/                 # validators, sync, verify, search, audit
└── tests/                   # fixtures for the validator harness
```

### Why role-based packs, not frameworks

Work is organised by **role**, not by framework. Framework specifics live as
`references/<framework>.md` inside each pack.

The payoff is that one `api-architect` agent works for every backend, and one `schema-architect`
works across Postgres, MySQL and Mongo. Adding a new framework means dropping in one reference
file — the agents adapt with no changes.

Meet a framework it has never seen? `/setup-project` writes the reference on the fly and every
future project reuses it.

### Finding things in 431k lines

The knowledge base is far larger than any context window, so Refract ships a lexical search layer —
`scripts/pack-search.py`, pure standard-library Python, no network:

```bash
$ python3 scripts/pack-search.py "multi-tenant data isolation leak"

35.03  agent    multi-tenant  templates/domains/multi-tenant/lenses/multi-tenant-review.md
33.66  command  multi-tenant  templates/domains/multi-tenant/commands/tenant-leak-audit.md
30.80  rule     multi-tenant  templates/domains/multi-tenant/rules/multi-tenancy.md:72
```

It indexes over 5,000 row-shaped entries and answers in well under a second. Rows are **pointers,
not answers** — they cite the path to read, they do not replace the prose. Narrative discipline
files are deliberately left unindexed. See [docs/RETRIEVAL.md](docs/RETRIEVAL.md).

---

## `/setup-project` in practice

It works on empty folders and on decade-old codebases, and detects which case it is looking at.

```
/setup-project "Multi-tenant SaaS: NestJS API + Angular admin + Nuxt storefront, Stripe, multi-tenant"
/setup-project "Django + React + Postgres, GDPR-compliant CRM"
/setup-project "Go CLI that syncs DNS records — no database"
```

On an existing project it scans first, identifies gaps, proposes enhancements, and applies them
without overwriting your work. It always shows a plan and waits for approval before executing.

**Three modes, deliberately not redundant:**

| Mode | What it does | When to use it |
|---|---|---|
| `--enhance` | Adds missing files only; never touches existing ones | First pass on a half-configured project |
| `--refresh` | Backs up, then brings the install to the current Refract: each installed file that differs from its pack file is three-way merged against the version it was installed from, and no line the project wrote is lost | Pack version drift or structural upgrade |
| `--refine` | Round two — deepens existing artifacts against the real code | When round-one output feels generic |

**What `--refresh` writes, and what it leaves for you.** A line the project changed or removed stays
as the project has it, even when the pack later rewords it; a clash keeps the project's side and
is listed in `.claude/_merge-decisions.md`. A file the project edited that has no exact base in
its git history is deferred and listed, never woven. Each decision is a row in
`.claude/_refresh-decisions.md`, updated where it stands, so a second refresh writes nothing. No
hook entry or permission denial is merged into a `.claude/settings.json` you edited: those the
project lacks arrive as `.claude/_proposed-settings-hooks.diff`, which `git apply` wires in one step.

**Domain tooling is generated from signals in your prompt.** Mention webhooks and you get
`/simulate-webhook` plus a signature-verification reviewer; mention multi-tenancy and you get
`/tenant-leak-audit`. Every strong signal gets at least one tool, and absent signals get nothing —
no speculative scaffolding.

### Round-two deepening

Round one anchors every artifact to surface signals. `--refine` then deepens them against the real
code through six extraction phases — entities, architecture, flows, emergent conventions, hot paths,
failure history — and re-anchors anything scoring below 70/100.

User-authored sections survive verbatim: they are marker-bracketed and SHA-256 verified. Runs are
idempotent and converge. Cost is capped with `--max-subagents=<N>`.

`--refine` does not stop at Claude Code. **Phase 4.8-DEEP** re-translates the deepened artifacts
into every selected adapter, so Cursor and OpenCode see the same round-two guidance. Each
per-adapter decision is logged to `.claude/_phase-4-8-decisions.md`.

Every run ends with a verdict: `PLATEAU-DEEP` (stop, it is as deep as the code supports),
`PLATEAU-WEAK` (grow the upstream signal first) or `NOT-PLATEAU` (run it again).

---

## Documentation

| Document | Read it when |
|---|---|
| [docs/INSTALL.md](docs/INSTALL.md) | Choosing between the plugin, the global sync, and per-project setup |
| [docs/COMMANDS.md](docs/COMMANDS.md) | You want the manual — every command, every flag, mode behaviours, flag conflicts |
| [docs/REFERENCE.md](docs/REFERENCE.md) | Something refused or surprised you — failure modes, discipline patterns, pitfalls |
| [docs/CHEATSHEET.md](docs/CHEATSHEET.md) | You want the one-page version |
| [docs/RETRIEVAL.md](docs/RETRIEVAL.md) | You want to query the knowledge base directly |
| [docs/FEATURE-LIFECYCLE.md](docs/FEATURE-LIFECYCLE.md) | You are taking a feature from idea to shipped |
| [docs/TASK-PROVIDERS.md](docs/TASK-PROVIDERS.md) | You are wiring `/task` to Trello, Jira, Linear or GitHub |
| [docs/AIDER-LOCAL-MODEL.md](docs/AIDER-LOCAL-MODEL.md) | You want to run this on a free local GGUF model |
| [docs/CHEAP-IMPLEMENTER.md](docs/CHEAP-IMPLEMENTER.md) | You want Opus to plan and review while DeepSeek Flash or GLM Flash does the typing |
| [CONTRIBUTING.md](CONTRIBUTING.md) | You want to add a pack, agent, rule or framework reference |

---

## Development

The framework has its own immune system. Doc-to-script drift and validators that silently regress
to always-pass are treated as build failures, not as someone's future problem.

```bash
bash scripts/test-validators.sh        # validator harness (good/bad fixtures)
bash tests/hooks/run.sh                # hook fixtures — guard-destructive, secret-scan, …
bash scripts/lint-tool-parity.sh       # adapter docs ⇄ registry ⇄ parity matrix
bash scripts/lint-validator-parity.sh  # every cited validator must actually exist
bash scripts/verify-doc-sync.sh        # docs ⇄ implementation
bash scripts/check-rule-budget.sh      # always-loaded rule budget
```

All of these run on every push and pull request via
[quality-gates.yml](.github/workflows/quality-gates.yml).

**Benchmarks.** `benchmarks/` ships fixture projects with deliberately seeded, documented defects so
detection rate can be measured rather than asserted. The harness is real; see
[benchmarks/RESULTS.md](benchmarks/RESULTS.md) for what has and has not been recorded so far.

**Extending it:** see [CONTRIBUTING.md](CONTRIBUTING.md). In short — a new agent drops into the
matching pack's `agents/`, a new framework is one `references/<framework>.md` file, and existing
projects never auto-upgrade, so a pull never changes how a working repository behaves.

---

## Troubleshooting

**Command not found** → the sync has not run, or it ran before the tool was installed. Check with
`ls ~/.claude/commands/`, then re-run `./scripts/sync-to-global.sh --apply`.

**`verify-sync.sh` reports drift** → something replaced a symlink with a real file, usually by
editing `~/.claude/` directly. Re-run with `--apply --force`.

**Hooks not running** → make them executable:
`chmod +x templates/repo-baseline/.claude/hooks/*.sh`

**A refresh installed hooks that never fire** → they are not wired yet. The refresh does not merge
hook entries into a `settings.json` you edited; apply its proposal with
`git apply .claude/_proposed-settings-hooks.diff`.

**`Blocked by card-record-gate: … its run record or requirement list does not hold`** → the lines
after it are the closure check's own `RECORD …` / `OPEN …` reasons (the task file's close, the
project's `closureCheck` and gate-check's FAILs are named the same way). Build the card through its routed command in this session
and close each finding; if the reviewers ran in another session, open the PR from that one (the
message names it). Opt out per project with `.claude/.no-card-record-gate`.

**`Stale install: … — run /setup-project --refresh`** → `/task` found a piece of the chain missing or
old — among them the delivery pack or `plan-critic`, a routed command without the run record, a
reviewer without its `refract/findings/v1` clause, a closure check older than the current record
format. It stops before moving the card; refresh the project, then run the card again.

**`reviewer … returned no findings object — dispatch it again`** → that reviewer answered without
its `refract/findings/v1` object, so `persist-review.sh` stamped nothing. Dispatch it again by its
`subagent_type`.

**The stop reports a worktree `NOT verified`** → `verify-gate` could not run its tests there (no
installed dependencies, a runner that exits 126/127, or a test script that printed
`refract-cannot-run: <reason>`). It is reported, not passed and not blocked: install the
dependencies in that worktree and stop again.

**Undo a scaffold** → delete `.claude/`, `ai/` and `CLAUDE.md` in the target project.
Everything else is yours.

**Start over completely** → `./scripts/sync-to-global.sh --unlink --apply` removes everything
Refract installed, and touches nothing else.

---

## Contributing

Issues and pull requests are welcome — start with [CONTRIBUTING.md](CONTRIBUTING.md). Please run the
gates above before opening a PR; they are fast, and they catch the drift class of bug that this
repository exists to prevent. Security reports go through [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE) © Adnan Mokhtar
