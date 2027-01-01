<div align="center">

# Refract

**Write your AI coding setup once. Run it in every tool.**

Refract is a portable engineering brain for AI coding agents. You maintain one source of truth —
commands, agents, rules, and 24 role-based knowledge packs — and it compiles itself into the
native format of every AI coding tool on your machine.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Tools](https://img.shields.io/badge/tools-12-blue.svg)](#supported-tools)
[![Packs](https://img.shields.io/badge/packs-24-blueviolet.svg)](#whats-inside)
[![Commands](https://img.shields.io/badge/commands-189-orange.svg)](#the-commands)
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

**→ `/align`** finds where the code does not follow a rule the project has declared, and fixes it in
place. It never invents a rule. It needs the `align` pack: `/setup-project --include=align`.

### "Something's wrong with this codebase, but I don't know what."

Is it the architecture? The queries? A missing index? An auth hole? Bundle size? You would have to
run five different audits and then decide which findings actually matter.

**→ `/audit`** looks at everything in one pass: architecture, code quality, security, database,
performance, load, infrastructure, observability. It ranks what it finds by *harm at your target
load × how much it reaches × cost to fix*, so the five that matter come first.

### "This project is 70% finished and I've lost the map."

Half-wired features. Functions that `return null // TODO`. A settings page that saves to nothing. A
create flow with no delete. You know there is work left; you cannot see its shape.

**→ `/roadmap`** asks six questions of every area: what is a stub, what is not connected, what does
one entity have that its sibling lacks, what did the docs promise, what do products of this kind
always have, and where does a flow end nowhere. It orders what is left into phases, and changes no
code until you ask it to build.

### "The agent has no taste, and no memory of ours."

Every session starts from zero. It does not know your layering rules, why you chose that queue, or
which module is load-bearing.

**→ `/setup-project`** reads the codebase and writes that knowledge down — conventions, entities,
architecture, hot paths, past failures — as files the agent loads every session. **24 role-based
packs** supply the expertise (backend, security, database, frontend, ui-ux, and 19 more) rather than
one generic prompt.

### "I set all this up. Then I opened Cursor."

Then Gemini CLI ships something interesting, a teammate swears by OpenCode, and your CI box only has
Aider. Every one of them wants your conventions in its own bespoke format.

So you copy-paste. Then the copies drift. Then you stop maintaining eleven of them.

**→ This is the part no other setup solves.** Refract keeps one source of truth and compiles it into
each tool's native format.

> Don't know which command you want? **`/do "the sidebar feels cramped"`** picks one for you.

## Why this one, and when not

Most popular setups are general: the same skills for every project. Refract has a general half, the
commands, and a half that exists only after `/setup-project` has read your repository: **an expert in
this code and this business.**

- **It knows your business.** The rules of your product, each with the file that decides it and the
  test that holds it, are shown to whoever is about to touch that file. So is what you said once.
- **The right experts, and only those.** A script reads the change and names who should read it: money,
  access, the database, a screen. All at once, once, while a tester uses the running app.
- **"Done" is checked, not claimed.** Hooks refuse a finished job with a red check, a missing reader or
  an untested rule.
- **It measures itself.** `/review-workflow` counts where time and tokens went, and mends the way of
  working. What does not beat the model alone is mended or named for removal.
- **Twelve tools, one source.** Change the editor and keep all of it.

What was measured, with its limits:

| | The model alone | Refract |
|---|---|---|
| Planted faults found, a project no writer had seen, 8 packs | 85% | **99%** |
| The same on a newer model, three weaker packs, whole projects of 343 faults | 175 | **197** |
| 16 real past faults of one project, same model (the reviewer of superpowers: 7) | 6.5 | **9** |
| One real card built twice, two blind judges, of 100 | 77.5 | **90** |
| The same card, minutes | **24** | 47 |
| The same card, thousand tokens written | **74** | 178 |

The newer model narrows the gap, and the second and the last three rows are one run each: a direction, not a verdict. They say what you buy: fewer
faults come back, and the first pass costs more. The sources are in the [changelog](CHANGELOG.md).

**Come here** when a mistake is expensive: money, permissions, customers' data, several people or several
tools on one codebase, a product that will live for years.

**Do not** for a script, a prototype or a weekend project: the model alone, or a small set of skills, is
faster and good enough.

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

### Who calls whom

![Who calls whom: you type a command or use plain words; a command follows its steps, may call another command, and calls the agents the job needs; an agent opens the skill for the check at hand; a skill runs a script; rules, project knowledge and patterns are read before the work; hooks run by themselves around every step](assets/who-calls-whom.svg)

| Part | What it is | Who calls it |
|---|---|---|
| Command | A whole job with its steps | You, or another command |
| Agent | An expert in one field | A command, or the session by itself |
| Skill | One written procedure of that field. An expert has several | An agent, a command, or the session by itself |
| Script | A tool that runs and returns a result | A skill, a command or a hook |
| Rules, `ai/`, patterns | How we work, what was decided, agreed answers | The tool loads the rules; whoever does the work reads the rest |
| Hook | The guard | Nobody: it runs around every step |

A part that nothing can reach, or that a caller names and never opens, is a fault: `/review-workflow` looks for both.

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
all eighteen commands cite by path — so the long ones like `/refract:setup-project` will not
find their files. Treat the plugin as a way to browse and try the light commands; treat the sync
above as the install.

[docs/INSTALL.md](docs/INSTALL.md) compares all three routes, and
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

Eighteen global commands. Each takes an optional scope — omit it for the whole project, or pass a
path or a plain-English description of the area you mean.

![The eighteen global commands grouped by intent — /do routes to the rest; create, plan, improve, integrate and maintain groups; plus the --plan handoff to /execute-plan and /verify-plan, and the /task card chain from the routed command to stamped reviews and the card gate](assets/command-map.svg)

| Command | What it does |
|---|---|
| `/do <description>` | **Start here.** Say what you want. A small change is built on the spot; anything else goes to the right command. |
| `/setup-project` | Reads a repository and writes its AI setup: rules, commands, agents, hooks and a knowledge folder. Any stack. |
| `/scaffold-project` | From an idea to a repo that boots: three stacks to choose from (mostly JavaScript and TypeScript, and Flutter for a phone app), the official scaffolder, the architecture, a look and one real first page. |
| `/refine-prompt` | Turns a rough idea into a prompt that is ready to run, and names the command to run it with. It never runs it. |
| `/roadmap` | What is missing in an unfinished project, in phases. `--build` builds one phase per run. |
| `/audit` | Everything wrong in existing code, on every axis, ranked. When you type it, it then fixes in order; asked in words, it stops at the report. `--plan-only` never edits. |
| `/optimize` | Makes finished code simpler and faster without changing what it does. The structure first, then the code, then measured speed. |
| `/align` | Fixes code that does not follow a rule the project declared: a wrapper, a token, a name, a layer. |
| `/refactor` | One known target, one known kind of move (extract, rename, flatten, split…). Behaviour stays the same. |
| `/polish` | Adds the finish that working surfaces lack: states and hierarchy on screens, one envelope and error shape in an API, consistency in a schema, platform habits on mobile. |
| `/unify-surfaces` | Puts every table, form, header, tab bar, filter, button or validation behind one shared implementation. Web and React Native screens only. |
| `/task <ref>` | One card from Trello, Jira, Linear, ClickUp or GitHub: understood, planned, built, reviewed once, with a pull request and test steps on the card. `refine` studies the whole queue first. |
| `/delegate` | Dispatch one bounded task to a **different** AI CLI (Codex, Cursor, Aider, OpenCode…), then review its diff and commit it yourself. The relay never commits — that stays your call. |
| `/setup-project-adapters` | Re-sync tool adapters for the current repository. |
| `/setup-project-health` | Read-only health report — drift, staleness, budget breaches, missing ADRs. |
| `/upgrade-dep` | Upgrades one dependency, framework or runtime to a named version, from the vendor's own list of breaking changes, and proves nothing broke. |
| `/merge-to <target> [<PRs>]` | Merge open PRs into the branch you name, after checking what they break together — migration order, conflicts, the tests the incoming diff reaches, an overlap review. Typed by a person only. |
| `/review-workflow` | How the work itself went since the last review: where the time goes, what is refused or goes red again and again, rules read late, faults found only after the code. Then it fixes the way of working and keeps the numbers. |

Another 171 commands ship inside the packs and install per-project when their pack is selected.

**Six global commands and 29 pack commands support `--plan`**: plan on a strong model, build on a
cheap one.

```
/optimize --plan               # writes .claude/plans/<file>.md, then stops before editing
/execute-plan <plan-file>      # builds it
/verify-plan <plan-file>       # compares the code with the plan
```

The plan file is self-contained, so you can also hand it to Cursor, to Aider, or to a colleague.

### A card from the board: understand, plan, code, one review

**The goal is efficiency and speed together.** Code that works for the business, and is clean, simple, fast and secure when it is
first written, so nobody goes back over it to mend its speed, its safety or its shape. Quality is not paid for with time, nor time
with quality. A person who knows none of this pastes a link: the workflow asks, orders and checks it for them.
**It thinks before it types:** each card says what it is for and what a specialist of that area would change, add or refuse, and a
question reaches a person only after a second reader failed to answer it from what is already written.

One short page ([`commands/task.md`](commands/task.md)) is all a card's session reads, and one file is all it writes: the
refine puts what is asked, every place it reaches and the answers there. **What a reviewer asks after the code is answered before
it:** the one home of each rule, every case (twice, partial, refused, failed half way…), the cost as data grows, who may, the
simplest way, the sibling each new file is written like. `card-file.py` refuses the code while an answer is missing, and shows the
project's own rules on the files the plan names. The build ticks the plan and ends with what happened and how long it took.

| Size, by what the change reaches | Before the code | Who reads it |
|---|---|---|
| line: a text, a colour, a clear condition | nothing | nobody: you try it |
| small: one known place | the home of its rule, its cases, a plan of a few lines | you; on a screen `ux-reviewer`; `app-tester` uses it |
| medium: a feature in several places | every place, role and design element, the reviewer's questions, the plan; read by `plan-critic` | `code-reviewer`, `ux-reviewer` on a screen; `app-tester` uses it |
| large: a system, or a rule that meets many others | the same, in slices | the same, with two `code-reviewer`s who share the files |

Sensitivity is a separate question. A change to a figure of money, a permission or the schema adds one specialist reader and
makes nothing bigger; a label on a money screen adds nothing. A money card also names the test for each thing that happens to the
figure later (an edit, a return, a second copy) before anybody reviews it. **A tester closes every card above a line:** `app-tester` walks
what was asked, then plays with it, inside ten minutes that a hook keeps, and the card says how much was walked. `/tester` is a round of
its own, over many cards or the whole product. `card-file.py` reads the file before the PR opens
(`card-record-gate.sh`).

**The full path** (`/task <card> --path=full`) runs only when a person asks: a design read before any
code, tests that fail first, the verifier's verdict, a reviewer for every area the diff touches, and
a run record checked against git before the pull request opens
([`card-run-record.md`](templates/snippets/card-run-record.md)).

More than one card in a call opens a session for each, two at a time; `--here` builds them in this
session one after another, and `"sessionPerCard": false` in `.claude/task-flow.json` makes that the
project's way. A single card is built where you type it.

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
- **At the end, one list** (`report: end`) of every decision the run made on its own, with why and
  where it is in the code. You approve it or send it back.
- **`tierGates: brief`** lets the approved brief and a plan reader stand in for the first two human
  gates of the strictest tier. Production, data, money moved and the merge always stay yours.

With no `askPolicy` a run asks and waits. `/setup-project` writes the recommended one only for a new
project; anywhere else its report prints the command that sets it. "Ask me" in a request asks more
for that run. The whole contract: [ask-policy.md](templates/snippets/ask-policy.md).

---

## Supported tools

| Tool | Surface | Format |
|---|---|---|
| Claude Code | Global — `~/.claude/` | Symlinks (live, no re-sync) |
| Gemini CLI | Global — `~/.gemini/commands/` | `.toml` custom commands |
| OpenCode | Global — `~/.config/opencode/commands/` | Markdown + agent mode |
| Kimi Code | Global — `~/.kimi-code/skills/` | `SKILL.md` |
| Qwen Code | Global — `~/.qwen/commands/` | Markdown |
| Codex CLI | Global — `~/.agents/skills/` | Open Agent Skills |
| Cursor | Per project | `.cursor/skills/`, `.cursor/agents/` |
| Windsurf (Devin) | Per project | `.agents/skills/`, `.devin/agents/` |
| Cline | Per project | `.cline/skills/` |
| Continue | Per project | `.continue/prompts/` |
| GitHub Copilot | Per project | `.github/skills/`, `.github/agents/` |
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
| **101 agents** | Specialised reviewers and architects |
| **230 skills** | Reusable procedures, as `<name>/SKILL.md` |
| **189 commands** | 18 global + 171 pack-level |
| **35 domains** | auth, payment, multi-tenant, real-time, search, ledger, … |
| **12 adapters** | One per supported tool |
| **169 scripts** | Validators, linters, sync, search and audit tooling |
| **4 overlays** | GDPR · HIPAA · PCI-DSS · SOC 2 |

### The guards that install with it

Setting up a project also installs hooks that run on every edit, every shell command and every
stop. Most are quiet; these can **refuse**, so they are worth knowing before one stops you:

| Guard | Refuses | Turn it off |
|---|---|---|
| `pre-edit-guard` | Edits to `.env`, keys, certs, lockfiles, generated and build output, and to the hooks that run (this project's and `~/.claude/hooks/`, compared by inode, so a symlink, `..` or a case variant reaches them too) | `.claude/.no-pre-edit-guard` |
| `secret-scan` | A write that **introduces** a credential — an API key, a token, a connection string. Removing one is always allowed | `.claude/.no-secret-scan` |
| `guard-destructive` | `rm -rf /`, force-push to a protected branch, `DROP TABLE`, `curl \| sh`, writes to a raw device | `.claude/.no-guard-destructive` |
| `guard-irreversible` | Nothing by itself: it **asks you** before an infrastructure apply, a cluster or cloud change, a production deploy, a migration on a database that is not local, or a release tag | `.claude/.no-guard-irreversible` |
| `test-lane` | A full test suite, an e2e run or a type check started outside the queue, so that parallel sessions take turns. The message gives the command to run instead | `.claude/.no-test-lane` |
| `module-boundaries` | An import that crosses a boundary **you declared** in `ai/modules.md` — `orders MUST NOT import from billing`. Silent until you declare one; it never invents a rule | `.claude/.no-module-boundaries` |
| `card-record-gate` | Opening a card's pull request, or moving the card to the review list, while its file (`card-file.py check`) or, on the full path, its run record does not hold | `.claude/.no-card-record-gate` |
| `questions-gate` | Sending a file that asks questions, or posting it on a card, while no second reader tried to answer them (`questions-check.py --sending`); once, ending a turn on "shall I fix it?" or a question of the business with no fresh record | `.claude/.no-questions-gate` |
| `verify-gate` | Stopping while a blocking check (the tests first) fails on what this session changed, here or in any git worktree it edited. A worktree whose tests could not run is reported as not verified, never as passed | `.claude/.no-verify-gate` |

`module-boundaries` is the only guard whose rules you write yourself. Nothing is enforced until
`ai/modules.md` has a `## Module boundaries` section, and the block message always names the file
and line the rule came from, so a refusal is arguable rather than mysterious.

The edit hooks answer in a git worktree exactly as in the main checkout: path-scoped rules, module
boundaries and the blast radius are read from the worktree that holds the edited file
(`.claude/hooks/_edit-root.sh`). An edit made through the shell is not seen by them.

Several guards run on `python3`, and read a command best with `jq`. Without a working `python3` the session says so when it
opens; a guard that then cannot check refuses where a wrong answer costs most (a card's pull request, a judge's call, a locked
test) and says elsewhere that it did not check.

`module-boundaries` reads the imports of TypeScript, JavaScript, Vue, Svelte, Python and Dart.

### The sandbox and the refused commands

The installed `settings.json` also turns on Claude Code's shell sandbox, and lets a sandboxed command run without asking
(`sandbox.autoAllowBashIfSandboxed`). Commands reach only the package registries and GitHub, listed under
`sandbox.network.allowedDomains`; add your own there (Flutter needs `pub.dev`). `permissions.deny` holds the commands it always
refuses. Read both before you accept the setup; each is yours to change in your project's copy.

### MCP servers

`/setup-project` works out which MCP servers your stack can actually use — a database server only
when it can identify the engine from evidence, a browser driver only when a frontend is present, a
task provider only when its credentials exist.

On an existing repo it **proposes first**: the findings go to `.claude/_mcp-recommendations.md` and
into the plan, and `.mcp.json` is written only after your OK. On a new repo they are written at once.

An ecosystem it can see but has no server package for is listed under **Unwired** and written
nowhere — a `<TODO: …>` sitting inside `args` is a startup failure disguised as config, so it is
never emitted. When a write does happen it is additive: existing keys are never edited or removed.

`.mcp.json` is Claude Code's format; Cursor (`.cursor/mcp.json`) and VS Code (`.vscode/mcp.json`)
are written alongside it, each with the schema it actually reads — VS Code's root key is `servers`,
not `mcpServers`. Windsurf and Cline keep MCP config per machine rather than per project, so those
are printed for you to paste.

```
refract/
├── commands/                # the 18 global commands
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

### Finding things in the packs

The knowledge base is far larger than any context window, so Refract ships a lexical search layer —
`scripts/pack-search.py`, pure standard-library Python, no network:

```bash
$ python3 scripts/pack-search.py "multi-tenant data isolation leak"

35.03  agent    multi-tenant  templates/domains/multi-tenant/lenses/multi-tenant-review.md
33.66  command  multi-tenant  templates/domains/multi-tenant/commands/tenant-leak-audit.md
30.80  rule     multi-tenant  templates/domains/multi-tenant/rules/multi-tenancy.md:72
```

It indexes about 3,000 row-shaped entries and answers in well under a second. Rows are **pointers,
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
| `--enhance` | Adds what is missing; where both have a file, the project's richer one wins | First pass on a half-configured project |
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
code through six readings — entities, architecture, flows, conventions, hot paths and failure history —
and rewrites the project-specific blocks that are still shallow.

What people wrote stays as it is. `--max-subagents=<N>` caps the cost.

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
| [docs/COMMANDS.md](docs/COMMANDS.md) | You want to choose a command and call it |
| [docs/REFERENCE.md](docs/REFERENCE.md) | Something refused or surprised you |
| [docs/CHEATSHEET.md](docs/CHEATSHEET.md) | You want every command in one table |
| [docs/RETRIEVAL.md](docs/RETRIEVAL.md) | You want to search the packs or a project's memory |
| [docs/FEATURE-LIFECYCLE.md](docs/FEATURE-LIFECYCLE.md) | You are taking a feature from idea to shipped |
| [docs/TASK-PROVIDERS.md](docs/TASK-PROVIDERS.md) | You are wiring `/task` to Trello, Jira, Linear or GitHub |
| [docs/AIDER-LOCAL-MODEL.md](docs/AIDER-LOCAL-MODEL.md) | You want to run this on a free local GGUF model |
| [docs/CHEAP-IMPLEMENTER.md](docs/CHEAP-IMPLEMENTER.md) | You want a cheap model to type while your session reviews |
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
after it say what is missing. Complete the card's file, or on the full path close each finding; if
the reviewers ran in another session, open the PR from that one (the message names it). Turn it off
for a project with `.claude/.no-card-record-gate`.

**`Stale install: … — run /setup-project --refresh`** → `/task` needs a piece this project does not
have, or has in an old version. It stops before moving the card; refresh, then run the card again.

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
