# REFERENCE

The manual to open when something refuses, surprises or fails: why it stopped, and the way back. What each command does is in [`COMMANDS.md`](COMMANDS.md); every flag is in the generated [`CHEATSHEET.md`](CHEATSHEET.md).

## When to read this

- The setup audit ended with `REFUSED — N mandatory check(s) failed`.
- A generated file still holds `<TBD>`, or a heading says `[SAMPLED: 10/412 files]`.
- `/setup-project --refresh` left `DEFER` rows, conflicts or a `_proposed-settings-hooks.diff`.
- A hook blocked a pull request, a stop or an edit.
- `/delegate` ended with an exit code, or its result says `committed: false`.
- `/migrate` or `/align` halted, or you want to run them phase by phase.
- You moved to a new machine.

## Table of contents

- [Four ideas behind every command](#four-ideas-behind-every-command)
- [`<TBD>` markers](#tbd-markers)
- [`[SAMPLED]`: only part of the repo was read](#sampled-only-part-of-the-repo-was-read)
- [When the setup audit refuses](#when-the-setup-audit-refuses)
- [`/setup-project --refresh`: what it merges](#setup-project---refresh-what-it-merges)
- [Long jobs: the shared flags](#long-jobs-the-shared-flags)
- [Migration end-to-end](#migration-end-to-end)
- [Align end-to-end](#align-end-to-end)
- [When a run asks you: `askPolicy`](#when-a-run-asks-you-askpolicy)
- [`/task`: why a card is refused](#task-why-a-card-is-refused)
- [`/delegate` — handing one task to another CLI](#delegate--handing-one-task-to-another-cli)
- [Memory system](#memory-system)
- [Validator scripts](#validator-scripts)
- [Hooks that refuse](#hooks-that-refuse)
- [Common pitfalls](#common-pitfalls)
- [New device setup](#new-device-setup)

---

## Four ideas behind every command

1. **Something is the truth, and the file says what.** Your existing code decides the shape of new code; V1 decides behaviour in a migration; a written convention decides in `/align`; the source decides when docs disagree.
2. **The work decides the weight.** `/add-feature`, `/fix-bug`, `/do` and `/task` size a change by what it reaches (line, small, medium, large), and money, permissions and database shape add one reader. The tiered run with human gates opens only when a person asks for it ([`FEATURE-LIFECYCLE.md`](FEATURE-LIFECYCLE.md)). Migration and align rows carry their own tier: trivial, standard or heavy.
3. **A script checks what can be checked.** Counting, comparing and matching is done by the scripts in `scripts/` and by hooks, because a rule that is only remembered is forgotten. A check that did not run prints `NOT RUN`, `SKIPPED` or `UNVERIFIED`, never "passed".
4. **Nobody grades their own work.** A reviewer that is not installed is reported as `UNREVIEWED(<axis>)` and the result is `INCOMPLETE`.

---

## `<TBD>` markers

A `<TBD>` in a scaffold file is a placeholder on purpose. Two files have them:

- `.claude/_codebase-scan.md`: module map, architecture, conventions, drift, suggested improvements (sections 8 to 15);
- `.claude/_refresh-extract.md`: decisions, corrections, intent, custom files and stack to keep (sections 2 to 9).

A script writes both files and fills the parts it can count. The run then fills the rest in place, and the final audit refuses while a required section is still `<TBD>`.

**What to do**

1. The run is still going: let it finish.
2. The run ended and they are still there: it was not complete. Usual causes are an interrupted session, or `--lightweight`, which skips the deep study by design. Run `/setup-project --refresh`. (`--include=<pack>` is not a cause: it only adds a pack.)
3. They survive a second complete run: that is a fault here, report it.

`{{ name }}` in a Vue or template example is real code, not a marker.

---

## `[SAMPLED]`: only part of the repo was read

`[SAMPLED: <seen>/<present> <unit>]` on a heading of `.claude/_extracted-codebase.md` means the section was written from a sample. Nothing is broken, but the run may claim less.

**You will see**

- **A `Coverage:` block on every run**, at 100% too, with the files cited, the files present and the excluded ones with reasons.
- **`[inferred: …; sampled 10/412 files]` instead of `[found:]`.** A sentence about "all repositories" drawn from ten of them is not stated as a fact.
- **`PLATEAU-WEAK (reason: coverage)`** from `--refine`, exit code 2, even with a high score. `PLATEAU-DEEP` is not given while a sample stands.

It is not `[EXTRACTION-WEAK]`, which means there was **no** signal and the pack's standard text was used.

| `PLATEAU-WEAK` reason | What happened | What to do |
|---|---|---|
| `signal` | there was little to learn from | let the code grow, then run again |
| `score` | the material was read and the files still read as generic | a fault of the generators, not of your repo |
| `coverage` | only part of the code was read | read more of it (below) |

**Three ways out**

1. Run again without `--lightweight`.
2. Raise the sample per category in the `extract-codebase-overview` skill, step 8 (ten files by default).
3. Accept it in writing, in `.claude/_setup-quality.md`: `coverage-accepted: <name>@<iso> — <seen>/<present> <unit> reviewed`. Only a person writes it, and it covers only those figures.

---

## When the setup audit refuses

`scripts/audit-setup.sh "$TARGET" --mode=<MODE>` runs at the end of a setup. It ends with `summary: pass: N  warn: M`, or with `REFUSED — N mandatory check(s) failed`. To look at a project without writing in it, add `--read-only`.

| The line | What to do |
|---|---|
| `_refresh-extract.md § "<section>" is still <TBD>` | fill the section (below) or run `/setup-project --refresh` |
| `_codebase-scan.md § "<section>" is <TBD>` | the same |
| `_codebase-scan.md § 15 has 0 structural recommendations; minimum 3 required` | on 1,000 lines of code or more, write three real proposals: what, why, where, effort, risk |
| `pack coverage — Missing rows addressed` | write the file, record `Skipped: <reason>`, or remove the pack |
| no backup found for a refresh | run it through the setup command; the backup is taken before anything is written |
| a row is neither applied nor recorded | decide it in `.claude/_refresh-decisions.md` with `apply-study-decisions.sh` (`--reject`, `--keep-ours`, `--resolve`, `--keep`) |
| `audit-setup.sh: command not found` | the links are missing: `./scripts/sync-to-global.sh --apply` from this repo |

| Section | Where its content comes from |
|---|---|
| Decisions kept | the project's ADR folder: titles and status |
| Validated corrections | `ai/dynamic/feedback-learned.md` |
| Project intent | `CLAUDE.md`, `ai/project-goals.md` |
| Custom rules, agents, skills, commands | files under `.claude/` that no pack ships |
| Implicit decisions | `extract-failures-from-history` |
| Stack and version, module map | `extract-codebase-overview` |
| Architecture | `extract-architecture-deeply` |
| Conventions, repeated patterns | `extract-conventions-emerging`, `extract-base-class-idiom` |
| Migration mapping (only in a migration) | `extract-v1-contract` |

**Keep `_refresh-extract.md`** after the run: the audit reads it. A `_refresh-knowledge-extract.md` is a leftover of an older version; delete it.

---

## `/setup-project --refresh`: what it merges

A refresh brings an installed project up to date and keeps every line the project wrote. Each installed file that differs from its pack file is merged from its exact base: the pack version that a version of your file, in your git history, equals. Then only what the pack changed since then arrives.

| What you see | What it means | What to do |
|---|---|---|
| a line you changed is unchanged | your side of a line wins | nothing |
| a conflict in `.claude/_merge-decisions.md` | both sides changed the line; yours was kept | read the pack's side, take it by hand if you want it |
| a `DEFER` row, "not merged by merge-decide.py — …" | no exact base: no history, an uncommitted edit, or no matching version | commit and refresh again; else merge by hand and record it: `apply-study-decisions.sh <target> --resolve='<pack/kind/file.md>:<note>'` |
| a new `refract/findings/v1` paragraph in a reviewer you edited | the full path of `/task` needs it | nothing |
| `/add-feature` replaced, with `## Project-specific — carried …` in it | an older command was superseded and your lines were moved | check that they read well where they landed |
| `track/<pack> → PROPOSED` | a pack was detected and is not installed | `/setup-project --include=<pack>` if you want it |

**The ledger**, `.claude/_refresh-decisions.md`, holds one row per decision. A second refresh of an unchanged tree changes nothing.

**Settings.** If you edited `.claude/settings.json`, a refresh does not touch it. What is missing is written to `.claude/_proposed-settings-hooks.diff`; apply it with `git apply`. `apply-baseline-sync.sh <target> --apply --wire-hooks` adds the hooks only.

**A pack command you rejected** because the project "has it already" should name the replacement (`→ use /<equivalent>`); the audit warns when typing the old name would do nothing.

---

## Long jobs: the shared flags

`/migrate`, `/align`, `/optimize`, `/polish`, `/audit` and `/unify-surfaces` keep `ai/<area>/progress.md`. The first run lists the areas; the next picks up the next one.

| Flag | What it does |
|---|---|
| `--status` | the progress, no work |
| `--resume` | go on with the area in progress |
| `--reset <area>` | do one area again |
| `--refresh` | look for new areas and add them; finished rows stay. Fixes nothing |
| `--re-audit` | check every row again, finished ones too, and fix what came back |
| `--ignore-ledger` | start as if nothing was done. The old ledger, report and progress are backed up first |
| `--restart` | set every area back to pending, with a backup. Commits already made stay |
| `--surface-blockers` | show what is halted |

`/refactor` has `--status` and `--resume` only. `/roadmap` keeps its state in `ai/roadmap/plan.md` and has `--status` and `--refresh`.

---

## Migration end-to-end

`/migrate` runs all of this for you. Use the steps when each one needs your eye. Pack: `/setup-project --include=migration`.

**Once**

```
/migration-scan        # reads V1 and V2, writes ai/migration/ledger.md, a row per feature
/migration-plan        # writes ai/migration/plan.md: phases by dependency
```

`--record-v1-inventory` on the scan also saves what V1 has, so `/compare-v1` can work later without a V1 tree. Record it again when the pinned V1 commit moves.

**For each phase**

```
/migration-phase 1 --audit-only   # 1. what differs. No code
/draft-phase-adrs 1               # 2. only when the audit raised decisions
/migration-phase 1 --chain        # 3. port every feature, unattended
/migration-gate 1                 # 4. runs by itself at the end of the chain; you can repeat it
```

1. Read `ai/migration/audits/phase-1.md`. A critical gap, another repo, a broken contract, a changed write path or a security point needs a decision.
2. Each draft is an ADR in `ai/decisions/`; `_phase-1-decisions.md` there lists them. Read each, then change its `Status: proposed` to `Status: accepted`. The chain does not start while one is only proposed.
3. The chain needs a clean tree: commit first. It ports each feature in order, checks that every gap found was closed, and commits. On a halt it writes `ai/migration/halts/<feature>-<iso>.md` and stops (`--no-stop-on-halt` goes on). Fix the cause and run the same line again.
4. The gate says PASS, or lists what is missing.

`/migration-fast <N>` does a phase side by side. `/migration-final` closes the whole migration and writes the plan to retire V1.

**How one feature is ported** (`/find-and-fix <feature>`; a risky one goes to `/port-feature`): compare V1 and V2, decide, edit, compare again, run the checks, record. It stops unless the gaps found equal the gaps closed. V1 wins by default. An accepted ADR that says V2 differs on purpose is kept. It asks you only when the fix needs another repo or an API change, when V1 has a security, privacy or legal fault that V2 fixed, when V1's behaviour cannot be determined, and when V1 lacks a guarantee the project requires.

**V1 still changes.** `/migration-sync` brings over what V1 merged since the last time:

```
/migration-sync                    # everything new
/migration-sync the orders module
/migration-sync --analyze-only     # what changed and what it means, no code
/migration-sync --until=v1.43.0
```

It first proves the local V1 equals its remote. The point it reached is in `ai/migration/sync-state.md` and moves only past commits that are fully settled. With no such point it halts; `--bootstrap` declares "equal as of now". A commit that only reshapes V1 is not ported.

**Checking it.** `/compare-v1` is the read-only audit, with V1 read at the pinned commit. One reader takes both trees whole up to about 40,000 words; a larger pair is split by feature among at most four helpers. It tries to disprove each finding and gives a verdict; without a V1 tree (`--v1-inventory=<dir>`) it never says GO. `/find-and-fix --from-audit=<report>` closes what it found, each with a test that fails first. Rows that belong to another pack are printed with their owner.

**Never porting a feature.** `/migration-deprecate <id> --adr=<NNNN> --reason="<text>"` (`--symbol=<name>` names what to search for) first counts who still uses it. Any live use halts and lists the callers.

**Another repo must act first.** `/cross-repo-task register` records the blocker and writes the request to send; `drain` checks the answer and ports the waiting rows. `/migration-final` stays incomplete while one is open.

---

## Align end-to-end

`/align` runs all of this for you. It finds code that breaks a convention the project **declares** (a lint rule at `error`, a written line in `ai/conventions.md`, an ADR, the glossary, a token, a named wrapper) and quotes the line for each finding. Security, speed, data, error handling and dead code are not its classes: those rows are printed with the command that owns them.

```
/setup-project --include=align
/setup-project --refine      # only if the conventions are not written down yet
/align-scan                  # ai/audits/<date>-align.md and the ledger
/align-plan                  # ai/align/plan.md
/align-phase 1               # row by row …
/align-gate 1                # … then the exit check
/align-fast 2                # or a phase unattended, with its own gate
/align-final
```

- **Nothing declared, nothing to do:** every class prints `N/A (no declared convention)`.
- **A split nobody decided** (half the code does it one way) is shown for a person to settle and makes no row.
- **A line the setup wrote by itself** waits at `pending-ratification` until a person confirms it.

**How a fix is proved**

| Class | Meaning | Proof |
|---|---|---|
| EQ | exactly equal: a token's value, a wrapper's defaults | no difference in the computed or compiled style |
| VC | the look changes | waits at `pending-approval` for `approval: <name>@<iso>` from a person |
| FN | a declared behaviour is added | a test that fails first |

One row is one commit. Tests, snapshots and the rule files are read-only in an align commit. The vocabulary of fixes is closed, 21 verbs ([`align-discipline.md`](../templates/packs/align/rules/align-discipline.md)); anything else belongs to `/refactor` or a feature.

**It halts** when the fix would change more than its class allows, when the wrapper the rule names does not exist or cannot do the job, and when a heavy row has a consumer the plan missed.

**The wrapper or gate is missing.** Never invent it inside an align fix:

```
/align-park <id> "<reason>" --blocker=idiom-missing
/add-feature <the missing part>          # when the code really lacks it
/setup-project --refine                  # declares what the code now has
/align-unpark <id>
/align-phase <N> --start-from=<id>
```

A HIGH row (permission, tenant or sign-in) is refused unless `--override-high="<who decided, and until when>"` is given.

### In both migration and align

- **A heavy row waits for a person.** It stays at `pending-review` until someone writes `reviewer_approval: <name>@<iso>` in its ledger row and commits it. The next gate run accepts it.
- **Wrong weight?** `/migration-promote-tier` and `/align-promote-tier` change a row's tier and add what the new tier needs. Going down needs `--reason`, and is refused for security and permission rows.
- **The rules moved.** A scan compares the rule files with the last scan and lists the rows a change touches; `/migration-replan --include-drifted` and `/align-replan --include-drifted` plan them again.
- **Just this area.** `/migration-recheck the sidebar` and `/align-recheck the orders module` need no plan and no ledger. They look fresh and fix in place; `--re-detect-only` only reports. `/migration-recheck --phase=3` walks a finished phase again without undoing it.

**What the setup learned is marked too.** In the `_extracted-*` files a claim is `[found: <path:line>]`, `[inferred: …]` or `[unconfirmed]`, and rules are anchored only to found ones. A person can stamp a file as read (`approved_by`, `approved_hash`); `/setup-project-health` warns when it changed since.

---

## When a run asks you: `askPolicy`

One setting in the tracked `.claude/task-flow.json` decides when a run stops for you, in every command ([`ask-policy.md`](../templates/snippets/ask-policy.md)):

| Field | Values | Says |
|---|---|---|
| `technical` | `decide` · `ask` | a technical choice is made from the project's rules, or asked |
| `business` | `ask` · `decide-and-report` | a rule nobody wrote, money, who may do what: asked, or decided and listed |
| `plan` | `approve` · `no` | the plan waits for your OK, or not |
| `midRun` | `park` · `ask` | a question met while building holds only its piece, or waits |
| `report` | `end` · `none` | one list of the run's own decisions at the end, for you to approve or send back |
| `tierGates` | `human` · `brief` | on the full path's highest tier, the first two gates wait for you, or the approved brief and the plan critic stand in |
| `design` | `ask` · `judges` | you pick between looks, or blind judges do and you are handed one finished design |

- **Not set:** `ask`, `ask`, `approve`, `ask`, `none`, `human`, `ask`. A new project is given `decide`, `ask`, `approve`, `park`, `end`; a refresh never sets or changes it. `python3 .claude/scripts/task-file.py policy` prints the one in force.
- **Questions come once,** before the first line of code.
- **Always asked, whatever the setting:** deleting data or history, anything on production, money moved, a migration on live data, a choice that cannot be undone, and the gates kept for a person.
- **One run can ask more:** write "ask me", or `--ask`. Nothing in a request makes it ask less.

---

## `/task`: why a card is refused

**The normal path.** The card's file must pass `card-file.py check`: every "done when" line built and tested, every place answered, a money card's later cases each tried, the review closed. The hook `card-record-gate.sh` runs the check again when the pull request opens and when the card moves to review. Fix what it lists.

**The full path** (`--path=full`) also keeps a run record in `ops-local/refine/<card-key>/`, checked against git and against what each reviewer really wrote:

| Step | Refused when |
|---|---|
| the routed command runs | there is no `run.json`, or an installed part is too old (`Stale install: …`, before the card moves) |
| the design is read before code | code was committed before the `plan-critic` read it |
| tests come first | no failing run is recorded before the code |
| someone else verifies | the verifier's verdict is missing, failed or older than the code |
| every reviewer ran | its findings object is missing; dispatch it again. A record written by hand is refused |
| nobody dictates a review | the brief to a reviewer already contains the findings |
| the record holds | `requirements-check.py` prints a `RECORD …` line for each gap |

Reviewers that ran in another session count only there; the message names that session. A project can opt out with `.claude/.no-card-record-gate`. The format and every refusal: [`card-run-record.md`](../templates/snippets/card-run-record.md) § 8.

---

## `/delegate` — handing one task to another CLI

[`scripts/delegate-relay.sh`](../scripts/delegate-relay.sh) starts the other CLI and records what it did. Exit codes 2 to 6 mean **nothing was started**.

| Exit | Meaning | What to do |
|---|---|---|
| `0` | it ran and finished | review the diff |
| `1` | it ran and failed, timed out or made a commit | read `result.json` |
| `2` | wrong usage: also a missing `--model` where the CLI has no safe default, or `--session` on a CLI the relay cannot resume (`opencode`, `aider`, `cline`, `kimi`, `qwen`) | correct the line |
| `3` | the CLI is not installed | `delegate-relay.sh --list` shows what is |
| `4` | not a git tree, or uncommitted changes | commit, or `--allow-dirty` |
| `5` | `--read-only` refused: this CLI has no such mode | drop the flag or pick another CLI |
| `6` | the target is this repo itself | use a throwaway repo, or `--allow-self` on the relay |
| `9` | the relay almost wrote git history | report it |

- **`committed: false` does not mean nothing was committed.** It says the *relay* did not commit. `git.headMoved`, `git.commitsAhead` and `git.commits` say what the CLI did.
- **`--read-only` is a check, not a wall.** The other CLI runs as you, with your credentials. Read `readOnly` in `result.json`. A task that must not touch the machine belongs in a container.
- **Calling the relay yourself:** its flag is `--implementer=`, not `--to=`, and it does not know `--plan`.

---

## Memory system

**The host's memory**, per person and per machine. Refract does not write or search it.

- `CLAUDE.md` in the project, in a subfolder, and in `~/.claude/`: loaded into a conversation.
- `~/.claude/projects/<project>/memory/`: notes the host keeps about you and the project.
- Session transcripts, for `/resume`. Refract stores only a pointer to them, because a transcript can hold passwords and customer data.

**The project's memory**, the `ai/` folder: tracked in git and shared with the team.

1. `/learn-from-task` writes raw entries, each with its date and source, to the files listed in [`learning-sink.md`](../templates/snippets/learning-sink.md): eight in `ai/dynamic/`, and `ai/failures/_index.md` for what did not work.
2. When an entry has proved itself, `/promote-pattern`, `/promote-decision` or the `knowledge-curator` agent makes it a pattern, an ADR, a convention or a rule. The table there gives each threshold.
3. `/recall <query>` finds it again. `touch .claude/.recall` lets a hook add the three best matches to each prompt; it never blocks.
4. `/eval` checks that the knowledge still leads to the right answer, and writes `ai/evals/_scorecard.md`.

A lesson stays in its project. Search matches words, so a query in other words can miss. How it works: [`RETRIEVAL.md`](RETRIEVAL.md).

---

## Validator scripts

In `scripts/`, linked into `~/.claude/scripts/`. A line that starts with `ERR` or `FAIL` names its check; search the script for that name to see the exact condition.

| Script | Checks |
|---|---|
| `audit-setup.sh` | a finished `/setup-project` run |
| `audit-adapter-coverage.sh`, `audit-anchoring.sh` | every tool got its files; rules name real things of this project |
| `validate-migration-artifacts.sh`, `validate-align-artifacts.sh`, `validate-optimize-artifacts.sh`, `validate-refactor-artifacts.sh`, `validate-polish-artifacts.sh`, `validate-audit-artifacts.sh`, `validate-unify-surfaces-artifacts.sh` | the ledger and reports of the command of that name: citations exist, only allowed verbs, gaps found equal gaps closed |
| `migration-detect-existing.sh`, `migration-validate-paths.sh` | does V2 have the feature already; do the planned paths fit V2 |
| `audit-file-health.sh` | which files of a repo deserve attention |
| `sync-to-global.sh`, `verify-sync.sh` | link this repo into `~/.claude/`; are the links right |

**Read without writing.** `--stdout` (or `--no-write`) prints the report and writes nothing in the target: `audit-anchoring.sh`, `audit-adapter-coverage.sh`, `study-existing.sh`, `pack-coverage-scan.sh`, `deep-codebase-scan.sh`, `refresh-extract-checklist.sh`, `detect-mcp.sh`. `migration-detect-existing.sh` takes `--no-write`, `audit-setup.sh` takes `--read-only`, and `--report=<path>` (with the `=`) moves the report. The `apply-*.sh` scripts write by purpose, and only with `--apply`.

### For pack authors: `validate-pack-consistency.sh`

It checks that each pack's lists, versions and files agree. Two of its checks surprise people:

- **3b, a fallback must deliver something.** A topic whose `fallback:` is `stub-from-sections` with no `sections:` would give the project an empty file: `STUB-NO-SECTIONS`, always a failure. `STUB-OVER-SOURCE` means a finished file of that name exists; decide, and record the reason in [`_topics-strategy-baseline.md`](../templates/packs/_topics-strategy-baseline.md).
- **8b, `_examples/` is not documentation.** That file is what a project **receives** when there is no signal, so it must say what its source says.

| What you see | What to do |
|---|---|
| `FAIL <pack>: _examples/<name>.md [<RULE>] <detail>` | cut the fallback again from its source (`--recopy-apply` for an exact copy). Right as it is? Add a line with a `# reason` to [`_fallback-baseline.md`](../templates/packs/_fallback-baseline.md) |
| `WARN … no longer reproduces - drop its line` | delete the baseline line |
| `WARN baseline line ... carries no # reason` | write the reason; until then it hides nothing |

It compares text. A rule you removed from the source can still stand in the fallback with the check green. `CONTRIBUTING.md` § 5b has the author's list.

### Running a ledger with another tool

`/migrate`, `/align`, `/optimize` and `/polish` send work to several agents at once. For a tool that cannot, these scripts start one process per ledger row:

```bash
~/.claude/scripts/align-parallel.sh --tool=aider --parallel=4
~/.claude/scripts/audit-parallel.sh --pack=security --tool=codex --parallel=4
```

Also `migrate-parallel.sh`, `optimize-parallel.sh` and `polish-parallel.sh`; tools `claude`, `codex`, `opencode`, `qwen`, `kimi`, `aider`. Build the ledger first with the command itself. Flags: `--max-tasks`, `--status`, `--ledger`, `--log-dir`, `--dry-run`. Logs are in `ai/_parallel-runs/`.

---

## Hooks that refuse

The hooks are in `templates/repo-baseline/.claude/hooks/`; each header says what it refuses and why.

| You see | Hook | Way forward |
|---|---|---|
| `Blocked by card-record-gate: …` with `RECORD …` or `OPEN …` lines | `card-record-gate.sh` | close each line; [`/task`: why a card is refused](#task-why-a-card-is-refused) |
| `… Name the branch literally — gh pr create --head <branch> …` | `card-record-gate.sh` | add `--head <branch>` |
| `its checks did not finish in …s` | `card-record-gate.sh` | raise `REFRACT_CARD_GATE_TIMEOUT` (240 s, at most 280) |
| `questions-gate: …` | `questions-gate.sh` | search each question again, send it to the second reader, write `questions.md` beside the file |
| `The clock: … minutes are over` | `agent-clock.sh` | nothing: the tester writes its report. Its minutes: `"minutes": {"app-tester": 12}` in `.claude/testing.json`; off: `.claude/.no-agent-clock` |
| `This change is not closed: …` | `readers-gate.sh` | send the reader or the tester it names, or say in one line why not; it asks once, and once more after the commit. Off for a project: `.claude/.no-readers-gate` |
| the stop is blocked and a worktree is named | `verify-gate.sh` | a check failed in a tree this session edited: fix the cause. The stop after a block goes through |
| `[<worktree>] NOT verified — could not run: <reason>` | `verify-gate.sh` | install the dependencies there. It does not block |
| `stopped at the deadline` | `verify-gate.sh` | run the suite yourself, or raise `CLAUDE_VERIFY_GATE_BUDGET` (480 s; keep it under the hook's 600 s) |
| `.claude/hooks/_edit-root.sh is missing` | the edit hooks | a warning: no rule was applied to this edit. Run `apply-baseline-sync.sh` or `/setup-project --refresh` |
| the tool asks you to approve a deploy, an infrastructure change, a remote migration or a release tag | `guard-irreversible.sh` | a person answers; the agent never does |
| a full suite or a type check is refused | `test-lane.sh` | run it the way the message says, through `test-lane.sh run`. One named test file or a lint is not stopped |
| an agent's write to a file of a delivery run is denied | `artifact-ownership.sh` | the agent the message names writes it |
| exit 2 from `persist-review.sh` | `persist-review.sh` | the reviewer corrects its findings object |
| a brief to a reviewer is refused | `judge-bash-guard.sh` | send the run id and paths, not findings |
| reopening a locked acceptance test is denied | `test-lock.sh` | to add, tighten or repair one: `lock-acceptance.sh --amend`. To drop or loosen one, the requirement must have changed: record which, and report `SPEC_CONFLICT` |

A file changed only through a shell command is not recorded by the edit hooks, so no path rule is applied to it and its worktree is not checked at the stop.

---

## Common pitfalls

### Mid-run interruption leaves `<TBD>`

A setup that was stopped before its apply step finished leaves placeholders in `_codebase-scan.md` and `_refresh-extract.md`, and the next audit refuses. Run `/setup-project --refresh` again.

### `--lightweight` and `--minimal` install less

`--lightweight` skips the deep study. `--minimal` installs only each pack's essentials; `/setup-project --enhance` later adds the rest.

### The migration chain does not start

The tree has uncommitted work, or an ADR of the phase still says `Status: proposed`. Commit; accept or edit the ADR.

### Other tools behave differently after an edit

`~/.claude/` is linked to this repo, but a project's `.claude/` and its adapters are **copies**. After you edit `.claude/` in a project, run `/setup-project-adapters` there. After this repo changed, run `/setup-project --refresh`.

---

## New device setup

```bash
# 1. Clone to a stable place, not inside ~/.claude/
git clone <remote> ~/Workspace/Projects/refract
cd ~/Workspace/Projects/refract

# 2. Link it
./scripts/sync-to-global.sh            # shows what it would do
./scripts/sync-to-global.sh --apply
./scripts/verify-sync.sh

# 3. Restore ~/.claude/settings.json from your own backup; it is never synced
```

Then type `/setup-project --refresh` in each project, to bring its copy up to date.

---

## See also

- [`README.md`](../README.md) and [`INSTALL.md`](INSTALL.md): the install routes and what each one does not give you.
- [`COMMANDS.md`](COMMANDS.md): each command, explained. [`CHEATSHEET.md`](CHEATSHEET.md): every flag, generated.
- [`FEATURE-LIFECYCLE.md`](FEATURE-LIFECYCLE.md): from idea to shipped.
- [`RETRIEVAL.md`](RETRIEVAL.md): search over the packs and the project's memory.
- `templates/phases/`, `templates/decision-engine.md`, `templates/critical-execution-rules.md`: how the setup decides and works.
