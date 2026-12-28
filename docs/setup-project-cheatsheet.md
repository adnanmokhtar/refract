# `/setup-project`: cheat sheet

It reads a repository and writes its AI setup: `CLAUDE.md`, `.claude/`, `ai/`, and the files of the other tools you use. It does not change your source code. You type it; no agent starts it. The steps are in [`commands/setup-project.md`](../commands/setup-project.md), every flag in [`templates/quick-start.md`](../templates/quick-start.md).

It shows a plan and waits for your OK before anything is applied. Commit your work first: git is the way back.

## Which one do I type?

| Your project | Type |
|---|---|
| You are not sure | `/setup-project` (it finds the mode itself) |
| Empty folder, an idea in your head | `/scaffold-project` first: it makes the code |
| New project, no setup | `/setup-project "<what it is>"` |
| Code, but no `.claude/` or `ai/` | `/setup-project` |
| A setup with missing pieces | `/setup-project --enhance` |
| A setup from an older version | `/setup-project --refresh` |
| A setup that reads as generic | `/setup-project --refine` |
| A new AI tool on the team | `/setup-project --add-tool=cursor` |
| You only want to see the plan | add `--dry-run` |
| You only want to know its health | `/setup-project-health` |

## The modes

| Mode | What it does |
|---|---|
| CREATE | no code and no setup: everything, from your sentence |
| ENHANCE | adds what is missing; where both have a file, the project's richer one wins |
| `--refresh` | backs up, then merges each changed file against the version it was installed from. A line your team wrote stays as it is; what it cannot decide is listed for you |
| `--refine` | a second round: reads the code deeply and rewrites only the project-specific blocks of shallow files. What people wrote stays |
| `--upgrade` | brings the recorded setup format up to date, then does a refresh |

The usual order: set up once, work for a while, `--refine`, and `--refresh` when the packs change.

`--refine` ends with a verdict: `PLATEAU-DEEP` (stop until the code grows), `PLATEAU-WEAK` (nothing more to read, but still shallow; it names what is weak) or `NOT-PLATEAU` (run it again). Phase 4.8-DEEP carries the result to the other tools.

## Flags you may need

| Flag | Effect |
|---|---|
| `--dry-run` | the plan; only the backup, the reports and the code profile are written |
| `--yes` | approves the plan in advance |
| `--include=<key>[,<key>]` | adds a pack or a technical signal that was not detected. It never narrows the run |
| `--tools=<list>` or `--tools=auto` | which other tools to write for |
| `--add-tool=<name>` | one more tool, the others left alone |
| `--no-adapters` | skip the other tools |
| `--minimal` | only the files in each pack's `_essentials.md`. A later `--enhance` adds the rest |
| `--lightweight` | a small top-up with no deep reading; the report says what was sampled |
| `--force-keep-all` | never overwrite a file |
| `--force-replace-all` | overwrite every file that also exists in a pack |
| `--diff` | what changed in the packs since your setup; writes nothing |
| `--validate-schemas` | checks the JSON configs; writes nothing |

Only with `--refine`:

| Flag | Effect |
|---|---|
| `--max-subagents=<N>` | at most N helpers at once (default 8) |
| `--include-incidents=<path>` | also reads your postmortems |
| `--include-runbooks` | also writes `ai/runbooks/` |
| `--plateau-delta`, `--plateau-consumed`, `--plateau-score` | when it calls the setup finished (2, 0.85, 80) |

Tool names: `claude-code` `opencode` `cursor` `aider` `continue` `cline` `windsurf` `copilot` `codex` `gemini` `kimi` `qwen`.

Signals for `--include`: the folder names in `templates/domains/`, such as `payment`, `webhook`, `multi-tenant`, `background-jobs`. Business domains (shop, school, clinic) are detected, not included by flag.

## Flags that clash

- `--create` with `--enhance`, `--refresh` or `--refine`: refused.
- `--refine` with no setup, or with `--force-replace-all`: refused.
- `--force-keep-all` with `--force-replace-all` or `--refresh`: refused.
- `--include-incidents` or `--include-runbooks` without `--refine`: refused.
- `--enhance --refine`: both, in that order.
- `--enhance --refresh` and `--refresh --refine`: refresh wins.
- `--diff` or `--health` with a flag that writes: nothing is written.

There is no `--plan` here: use `--dry-run`.

## What it leaves for you

| File in `.claude/` | What it is |
|---|---|
| `codebase-profile.md` | what it learned about the code |
| `_refresh-decisions.md`, `_merge-decisions.md` | what a refresh decided, and the clashes |
| `_proposed-settings-hooks.diff` | hooks your edited `settings.json` lacks; apply it with `git apply` |
| `_mcp-recommendations.md` | servers your stack could use |
| `_setup-quality.md` | the scores of a `--refine` |

A new project also gets the recommended `askPolicy` (when a run stops to ask you). A project that exists never has it set by a refresh: the report prints the command that sets it. See [`ask-policy.md`](../templates/snippets/ask-policy.md).

## See also

- [`COMMANDS.md § /setup-project`](COMMANDS.md#setup-project) · [`REFERENCE.md`](REFERENCE.md) when something refuses
- `templates/packs/`: the pack catalog (24 tracks, 170 commands, 100 agents). `scripts/lint-tool-parity.sh` checks the first number and `scripts/verify-readme-stats.sh` the other two.
- [`TASK-PROVIDERS.md`](TASK-PROVIDERS.md) to connect `/task` to your board
