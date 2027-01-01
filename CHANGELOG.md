# CHANGELOG

All notable changes to Refract and its commands. Per-pack changelogs live under `templates/packs/<name>/CHANGELOG.md` (Hard rule A27).

The format is loosely inspired by Keep a Changelog. Versions follow Semantic Versioning at the command level: major = breaking artifact-shape change; minor = new capability; patch = fix or doc.

## [Unreleased]

### The plan knows what kind of work it is (2027-01-01)

A change met its specialists once the code was written, so what they asked was mended, never designed. A small card was asked nothing
about the cost of a read, and no specialist of speed read it after.

- `card-file.py ready` reads the kind of work from the files the card names (a read, the database's shape, a door, an outside call, a figure of money, a screen) and prints what its reader will ask. A small card with a read answers `Cost:`, one with a door `Access:`.
- A project names a `measure` command in `.claude/testing.json`; a changed read then carries `- measured: <read>: <n> → <n>` in its review, whatever its size. Reading a query says what it does; only the same request over a longer past says what it will cost.

### A new page shows its gain, a lone choice its price (2027-01-01)

What was left of the comparison with the popular workflows, each piece tried before it was kept.

- A new skill, agent or command is refused without its score beside the model alone on one task it is made for (`benchmarks/pages.tsv`, `scripts/lint-pack-evals.py`). The 520 pages that stood are on a list that only shrinks.
- `benchmarks/opens/`, new: 33 asks in plain Arabic and English, each in a fresh session. 22 of 24 opened the right page and 6 of 6 stayed out; the two misses named no screen and no service, and once they did, 3 of 3 each.
- `card-file.py check` asks that a choice made alone carries what undoing it costs: `<the choice> → if wrong: <its cost>`, on the `Notes:` line that was there, on cards above a line started from 2 January. The person is told them at the end.
- The four packs that had not beaten the model alone in October were run again on a newer model (Sonnet 5.6), three runs a side: code-quality found 7.7 of 10 planted faults through its command against 5.7; devops, learning and observability tied, because the model alone now finds nearly all of a small test. On their full projects, one run a side, no helpers and no scripts:

  | Planted faults found | The model alone | Our command | Time |
  |---|---|---|---|
  | devops, of 145 | 99 | 110 | 283 → 313 s |
  | learning, of 66 | 35 | 42 | 156 → 262 s |
  | observability, of 132 | 41 | 45 | 180 → 194 s |

  No page was worse, so none goes. A small test no longer tells two good answers apart: a page is judged on its full project.
- The packs' test questions ask for `path:line` first. The counter missed a right answer whose numbered title came before its place, and had called observability worse than no pack at all (44 against 74%) when both had named the same faults.
- Tried and left out: an outline of a long file before it is read whole. On a week's records it saves 0.1%, and costs more in half the cases, because agents already read by range.
- Tried and left as it was: starting fewer hooks. An ordinary command waits 0.15 seconds for them.

### Less carried in every step (2027-01-01)

Counted over one project's week, 7 sessions and 636 agents: nearly all of the cost is what each step sends again, not what is written. Readers of a change were a tenth of it; agents with no page of their own, sent to build, were more than a quarter.

- A judge or a proposer no longer holds the `Skill` tool (47 agents). It brought the list of every installed skill, about 11,000 of the 42,000 tokens a reader starts with, and in 200 runs of readers none used it: each reads a skill from its page. `lint-agent-contract.sh` refuses it from now on.
- `card-file.py team` writes each reader the change of its own files into one file, whole functions round each edit: nobody gathers it again with git.
- `implementer` also builds a piece of a card's plan, or a round of fixes; code handed to an agent goes to it before `general-purpose`, in pieces that end within about 60 steps.
- What does not wait on another answer is asked for in one message, said where every session reads it: three steps of four in the long sessions asked one thing.
- Before code is reused or written: does it need to exist, and does the platform already do it?
- `workflow-measure.py` says what sessions and agents start with, and how much they ask in one step.
- Counted after: the same reader, asked for one word, starts with 46,054 tokens where it started with 62,539.
- The README says what sets this apart, when to come and when not. Its card was built by the short form and by the model alone on 2026-12-30, and scored by two judges who did not know which was which: 91 and 89 against 75 and 80, in 47 minutes against 24.
- Tried on the same records and left out: a smaller context window for agents. The rebuilding after each summary cost more than it saved.

### A rule, its file and its test move together (2026-12-31)

A change left the rule it broke as it was, and the test of it, and both came up at the review or in a late test. In one project, of 34 merges in two weeks that changed a file a rule names, 21 left the page of rules as it was and nobody was told to read it; 5 of 212 rules named the test that holds them.

- `card-file.py ready` prints the rules on the files a plan names, before the code; `team` those that name a file really changed and were left as they were, for whoever reads it; `check` asks that they be counted, "3 still true", from cards started in 2027.
- A rule written in a change names the file that decides it, or says `no code`; `remember.py unnamed` lists those that do not, or whose file is gone.
- `remember.py held <path>`: the tests that hold the rules on these files, for a project's own check to run with the change.
- Tried and left out: naming the older tests from the plan's words alone, before any code. On 24 finished cards it named 13 of the 90 they went on to change.

### What was decided is looked up, not remembered (2026-12-31)

A person who has said a thing once was asked it again, or was offered a mend for what the business had chosen. Each time the rule to look first was written; nothing ran it.

- `what-is-written.py`, new: one search over rules, cards, decisions, a person's own files, comments, screen texts and the names of tests, in every language given, in two seconds on a repository of 10,000 files. `.claude/written.json` adds folders.
- `questions-gate.sh` also runs at the end of a turn: "shall I fix it?", or a question of the business typed in the chat, is held once until a fresh `findings.md` or `questions.md` passes. Replayed over nine days: 36 of 5,239 last messages.
- `session-start.sh read-first`: the files `.claude/read-first` names reach every session whole, and again after each compaction. Counted over 56 sessions of one project, 37 never opened the page that said "read this every session".
- A third reader. What the second could not answer is read once more, by someone told nothing of it, before a person is asked. A fault whose mend changes money, a right, the stock or saved records needs two readers to call it one; when they differ it is asked, never mended. Of 53 rows two lists had called faults, second readers left 31.
- `remember.py` and `.claude/remember.json`, new: what a person said once is tied to the words, files and lines that wake it. It speaks as the message arrives, in `card-file.py ready` and `team`, and `check` asks the card to answer it. A message that teaches ("mind this", "every time") is met with one question to the session: where will this act by itself, and what else of its kind would they have to say next? `/review-workflow` reads the days' messages for one that got no home.
- `remember.py about <path>` and the hook `recall-inject.sh` before a file is opened: the business's rules, the facts, the cards and the decisions that name it arrive by themselves, once a session and once a helper. They were written and stayed unseen until a person asked.
- `/tester`, `refute-before-report.md` § 0, `study-before-build.md` § 6 and the second reader's prompt start from that search.

### Nobody stands waiting (2026-12-30)

Timed on finished cards built again: whoever builds stood idle for a quarter of the time, waiting for the tester while the readers' findings were already in.

- `/task`, `/add-feature`, `/fix-bug`, `change-team.md`: the readers' findings are fixed while the tester walks, the first tests are written while `plan-critic` reads, and the wide checks run in the background. The same money card took 50 minutes instead of 61 with one reader more, and stood idle for half a minute instead of 18.
- `/task`: a fault's cause is seen to happen before any code; one card was built twice on the reason it gave, which was not the cause.
- A test that waits for a screen, a timer or a queue passes three times running before it is trusted.
- `ui-reviewer` reads a large change alone: on a medium one `code-reviewer` reads the same files, and on the one card tried without it two blind judges marked the result as high.

### An outside call has its reader, and a finished copy goes (2026-12-30)

- `resilience-reviewer` joins the team of a medium or large change that touches an outside call, a webhook, a queue or a consumer. In a month nothing had sent it, in a product built on them. Sent over two finished changes, it found in each a loss the other readers had passed, in two and a half and five minutes. A card started before is not asked for it.
- `finished-copies.py`, new: which worktrees hold nothing that others do not have, and takes away those you name. A copy with a commit, a change or a file of its own is refused, and says what it holds.

### A tester sent back gets a clock of its own (2026-12-30)

`agent-clock` counted from an agent's first call for ever, so a tester resumed for a second round was refused at its first command. Its round now ends with `SubagentStop`. The testers' pages also name faults of look: an exam with planted faults showed both testers reading the text and passing a switch that looked off while on.

### A replaced check says what the old one left out (2026-12-30)

`/task`, `/add-feature` and `plan-critic` ask it under `Home:`, before the code.

### A join refuses a mark the merge left behind (2026-12-30)

A file settled by hand kept its `|||||||` line, was committed and passed the joined test: no test reads a document. `join-cards.py` now stops before it commits, and names the file.

### The card's check finds node by itself (2026-12-30)

An editor starts the hooks without the shell's PATH, so `card-file.py` could not run a project's `reached` command and the gate refused the pull request of a card that held. It now looks where version managers keep node, after the PATH it was given.

### A tester closes every change, and the review of the work goes round (2026-12-30)

Of 34 cards in three days, one said that a tester had used what was built. The page asked for it; nothing made it happen.

- `readers-gate` asks for `app-tester` on any change above a line, whatever command built it, and `card-file.py check` refuses a card whose tester's line does not say how much was walked, or that says "not needed" on a changed screen.
- `agent-clock`, a new hook: a tester is stopped at ten minutes (an expert's round at forty), a reader is told once at ten. It has to write what it did not reach. Numbers: `minutes` in `.claude/testing.json`.
- `/tester` and `exploratory-tester`: a round of its own, several testers at once with no script, over many cards or the whole product. `play.mjs` gives them a browser that stays open between commands.
- A card says what became of the business's rules (`Rules:`): the one that changed is written in `ai/business-rules.md` in the same change, or why none did.
- `/review-workflow` is thirteen fixed parts taken in turn (`review-cycle.py`): one that holds is not read twice in a round, and a new round begins when all hold. It opens with a new table of `workflow-measure.py`: the stages each card's size owes and its file does not show, and the branches with code and no card's file.

### Runs on Windows, and a Windows machine says so (2026-12-30)

Until now nothing here had been run on Windows. The guards, the scripts and their tests ran on a real one (Git for Windows 2.56, Python 3.12, jq 1.8), and what broke is fixed at its cause.

- `.claude/scripts/windows/python3` stands in front of Python on Windows only: it finds the real one behind the Microsoft Store's stub, reads and writes UTF-8 with LF, and names paths with `/`. A project's own Python program is left as it is. The global install writes `~/bin/python3` for commands Claude types.
- Every script knows both names Git Bash gives itself (`msys`, and `cygwin` in today's version), and takes `jq`'s lines without the CR that `jq` adds there.
- A script that starts `bash` finds Git's, not the Linux one of Windows, and hands it its words as they are: Git's bash widened `*` and fell over on `.[].name`.
- A project's hooks keep Unix line ends in a Windows checkout (`.claude/.gitattributes`). `/setup-project --refresh` offers a project the two `env` lines it lacks: UTF-8 for Python, and Bash as Claude's shell.
- `audit-setup.sh`'s loss check read the paths Git Bash wrote as missing files and passed over them, so nothing was compared. It reads them now, and on every system a pair it could not open fails the check.
- `audit-setup.sh` no longer asks the time of 1,700 pack files, an answer nobody read: about 3,400 fewer programs a run.
- `.github/workflows/windows.yml`: the install, one command and a guard on each pull request that touches a script; every check after the merge.

### Every guard that cannot check says so (2026-12-29)

Read as a stranger who installs it, and tried with `python3` missing, broken, and replaced by the Microsoft Store's stand-in. Claude Code lets a call through on every exit but 2, so a guard that died looked like a guard that agreed.

- `card-record-gate.sh` held its whole program in one argument of 38,500 characters. Windows takes 32,767, so there it never started. The program is `.claude/scripts/card-record-gate.py` now, and a test refuses any hook that grows past the limit.
- `verify-gate` marked the work as verified when its check had crashed. Only a check that passed marks it.
- `judge-bash-guard` refuses every call of a judge it cannot check, for every judge in `REFRACT_JUDGE_AGENTS`; `test-lock` refuses an edit of a file a lock names; `questions-gate`, `artifact-ownership`, `readers-gate`, `persist-review` and `persist-verdict` say that they did not check. They share `_python.sh`, which also finds a Python 3 called `python`. The session says once, when it opens, that `python3` does not run.
- `guard-destructive` sees a push to a protected branch from another folder (`git -C`), with a flag, by full name or with `+`; a recursive delete by the program's path, with capital or long flags, whose dangerous target is not the first, or written against a `(` or a `;`; and reads the whole command without `jq`. A push is judged by the folder it runs in: each `cd` is followed, a `( … )` gives its folder back, `-C` is its own; one it cannot read is not guessed.
- The edit guards read a Windows path, and a notebook's edit goes through them. The lock files of Flutter, Ruby, PHP, Go, Bun and Pipenv, and Dart's generated files, are guarded too.
- `format-on-save` runs only the formatter the project has a config for. `post-commit-learn` reads Python, Dart and others, not only TypeScript.
- `test-lock` no longer refuses a command for another folder's file that shares a locked file's name.
- A workspace hands each edit and each shell command to its members' guards; before, nothing was guarded from the workspace's own session.
- `/setup-project` proposes MCP servers on an existing repository and writes after the OK only those the person chose (`detect-mcp.sh --apply --only=<server>,…`). The README and INSTALL say that the shell sandbox is turned on, what needs `python3` and `jq`, and what was not tried on Windows.

Imitated, not run on a Windows machine.

### A card's gate reads the file that says least, and works on Windows (2026-12-29)

Three cards built on a colleague's Windows machine reached QA with a red check. Run again as they arrived, their own check failed in two minutes: it had never been asked for.

- `card-record-gate.sh` knew a card's file by its `Branch:` line and its `## Done when`. A file with neither was no card, so its PR opened unread. A branch that brings code and adds one file there is now that card's branch, and the file must hold.
- The gate used signals Windows does not have, and stopped with an error that blocks nothing. It works without them now, and a gate that breaks refuses the PR and says so.
- `settings.json` sets `PYTHONUTF8`: Windows reads a file in its own encoding, so a dash or an Arabic letter in a card broke the scripts or was read wrong. The suites were run in such an encoding, before (dozens failed) and after (none).
- Scripts that start `bash` find it by PATH: on its own, Windows takes its Linux one.

Not run on a Windows machine: its missing signals and its encoding were imitated here.

### Eight tools were run, not only read about (2026-12-29)

Codex, Cline, Kimi, Copilot, Gemini, Qwen, Continue and Aider ran in a small project that holds the files the sync writes, against a local model that records what it is sent. Each page of `templates/tool-adapters/` says what loaded and whether a guard stopped a command. Cursor and Windsurf need a login and were not run.

- Cline, Copilot, Gemini and Qwen run a project's guards only after the person trusts the folder or approves the hook: each page says where.
- Copilot tells the model the exit code of a guard, not its reason, unless the guard answers in JSON.
- Continue's `cn` calls no hook: its page said it did.

### The always-loaded rules carry no header (2026-12-29)

- `migration-safety.md` holds only what a model gets wrong: a third of its length, the same limits.
- `code-quality`, `read-before-write`, `read-codebase-deeply` and `think-simplify-surgical` drop a header no tool reads.

### OpenCode's guards are a file, not a task (2026-12-29)

OpenCode runs no shell hooks. Each project's plugin was written by a model at setup, wired some of the hooks, in the shape of V1 only, and read its edit arguments from a place V1 does not put them after an edit.

- `templates/tool-adapters/opencode/guardrails.ts` is one tested file for V1 (1.18.29 or later) and V2. It runs the hooks `.claude/settings.json` lists, a project's own included, and the sync installs it.
- It reads every file of a patch, refuses what a hook would ask a person about, and refuses when a hook does not answer.
- Tried in OpenCode 1.19.5: a refused command and a refused file did not go through, an allowed file did. V2's side ran against its published types only.

### What the trials changed (2026-12-29)

The shorter pages were measured against the old ones, pack by pack, and our reviewers and design page against other popular ones.

- **Reviewers, 16 real past faults of one project, the same cheaper model:** no page found 6.5, the reviewer of superpowers 7, our two specialists 9 (twice). On 8 of them the official code-review plugin, whose text sends out several agents, found 3 where ours found 5, at three times the cost. Ours stay.
- **Design, two briefs built from nothing, blind judges in two rounds:** of 50, no guide averaged 38 over three scores, `frontend-design` 36.5 over four, our `creative-director` 36 over three: too few pages to call a winner, and no sign that either guide helps here. A line added to ours to put the job first averaged 32 over two and was taken back out. Not measured: either guide with its own look at the rendered page.
- **`/audit-data-quality`** names Airflow, dbt and CDC in its description again and says when to use it: without them it opened in none of three plain asks, with them in one of four.
- **`vector-index-audit`** says again why a narrow filter returns too few rows.
- **`/execute-plan`, `/ship` and `/catchup`** are rewritten like the other pages, 4,658 words to 1,978. Every halt, question to the user and forbidden action they held is still there. `/execute-plan` gains two answers it had no name for: `FAILED`, and `EXECUTED, NOT AUDITED` when its audit was skipped.

### Plain words reach every way in (2026-12-29)

Claude Code cuts the skill list to a share of the window. A large install asked for 85,648 characters and was given 30,000, and setup kept a description on five commands only: a person who typed no command reached little else.

- `visibility-levels.json` now says which commands and skills are ways in, listed with a description, and which are helpers another page calls by name. `apply-skill-overrides.sh` writes the helpers as `name-only` and sets `skillListingBudgetFraction` to 0.015 when the project sets none; `--small-window` keeps the old five. An entry already in the settings is never changed: a project set up before removes the `name-only` of the ways in it wants.
- The installed `CLAUDE.md` says that an ask which fits a listed skill opens it first.
- Measured on one project, 24 plain asks in two languages, one run each: the right page opened 15 times before, 20 after.
- `lint-description-budget.sh` measures the list as the tool cuts it now, 3 characters a token.

### Every page holds what a strong model does not know (2026-12-29)

The pages of all packs, domains, business domains, phases, snippets, oracles and the installed baseline were read whole and written again. A page says the goal, the limits and the facts that are missed; steps and general advice any reader knows are gone.

- **A project's own facts beat a longer page.** Setup writes a facts page for a field the project has (money, data, access, screens, outside services) with the new skill `extract-field-facts`, from the project's own past faults, and names it in the `skills:` of the agents that read that field. Refract holds the recipe; the facts stay in the project.
- **`other-readers.py`** names the files a change did not touch that work with the same names, the likeliest left behind first. The reviewing agents open them.
- `schema-reviewer` and `security-auditor` run on `sonnet`: on the same past faults it found as many, at about a third of the price.
- Pages that said the same thing are one page. `log-tail-method` is now the skill `log-tail`, still typed `/log-tail`; `threat-model-method` is part of `/threat-model`. `retire-merged-agents.sh` names a command as the new home.
- The search index reads classes numbered in a list, `3. **name:**`. Its floors for rule lines and domain checklists follow the shorter pages, 10% under what is there.
- Two tests cleaned the checkout itself when the system refused a temp folder. They now stop.

### The sync writes what each tool reads (2026-12-28)

`apply-adapter-sync.sh` still wrote places and fields the tools had left. `test-adapter-fixtures.sh` now runs it on a small project for every tool, twice, and reads the files it wrote.

- **Guards that did not fire are reported**: Aider's config without `git-commit-verify: true`; a V1 plugin in OpenCode, which V2 does not run; Cline's CLI, which reads only `.cline/hooks/`; a rule for Cline
  that lost its `paths:`; a Windsurf rule with no `trigger:`.
- **A judge is read-only in every tool that can hold it to that.** Cursor: `readonly: true`. Gemini, Kimi, Qwen, Devin: no shell, no edit. OpenCode: `permissions`, and V1's `permission`; measured on 1.19.5, the
  old `tools:` record stopped nothing and a judge could edit. Codex cannot be held to it: the agent is told.
- **`disable-model-invocation` survives**: in every skill made from a command, as `agents/openai.yaml` for Codex and `triggers: [user]` for Devin. Before, a command only the person may start became a skill the model could start.
- **One hook file wins.** Cursor, Copilot and Devin also run `.claude/settings.json`, so their own file is asked for only where that one has no hooks; Cursor keeps `guard-irreversible`, whose `ask` works only there. A
  hook in both is named as running twice.
- New places: agents in `.cursor/agents/`, `.codex/agents/`, `.gemini/agents/`, `.kimi-code/agents/`, `.devin/agents/`; commands for Copilot in `.github/skills/`; Windsurf, Kimi and Gemini share `.agents/skills/` with Codex;
  Qwen's rules with `paths:`; `~/.kimi-code/skills/` for the person's own Kimi. A dot in a command's name becomes a hyphen in its skill.
- No longer written: `.github/prompts/`, `.windsurf/workflows/`, `.kimi/`, `.cursor/commands/agent-*`. What is there stays, and one `LEFTOVER` line names it. The two scripts that served only `.kimi/` are gone.
- `/review-workflow` reads each tool's official docs again, and mends every file of the kind that differs.
- A description in quotes is no longer quoted twice; `kimi` and `qwen` are started with `-p`; the backup before a refresh holds the new folders too.

### Each tool's page says what that tool's own docs say (2026-12-28)

The twelve pages under `templates/tool-adapters/` were compared with the official docs of their tools, all read that day; each differed. Every page now opens with the day its docs were read and the pages read.

- Out of date and corrected: Gemini CLI, Windsurf (now Devin Desktop) and Qwen Code have skills, subagents or path rules we said they lacked; Cursor and Codex have project agents; Cline has path rules; OpenCode V2 does not
  run V1 plugins; Copilot prompt files are to be removed by February 2027; the Kimi page described an archived product; Continue is no longer maintained.
- Wrong and corrected: Aider's own commits skip the pre-commit hook unless `git-commit-verify: true`. Our page said the opposite.

### The reader is named before the report, in every tool (2026-12-28)

Tried in OpenCode with a free model, from plain words, on a toy shop: the rule said "once committed", the model never commits unasked, and no reader was named (0 of 2). Said as the step before the
last message, committed or not, it ran every time (6 of 6), and the money reader was sent on the last 3 of 3, after the change below.

- The rules block of `AGENTS.md` names `card-file.py team` in rule 8, beside running the check.
- A few lines of a money file still have no reader by themselves; the script now asks whether a figure can come out different, and how to say so.
- Python's cache beside the scripts is ignored: it counted as a file of the change.

### A small change has one reader, and its specialist is never forgotten (2026-12-28)

Six finished tasks were done again from plain words, with the pages and without. The pages found more; the general reader took 40% of their time and cost, and on eleven small changes found one fault
the checks would not have, a figure of money. On the one change of access, no security reader was sent, both times: the report said so and ended.

- `card-file.py team`: a small change goes to the specialist of what is sensitive in it, alone and with the whole of it; nothing sensitive, whoever built it reads it again. Medium and large are as they were.
- It reads what the change says, not only where it is: a customer's phone newly shown is access, a figure newly read is money, one that was already there is not.
- New stop hook `readers-gate` (`card-file.py unread`): a change of money, access or schema that this session wrote and no specialist read is asked for once. `.claude/.no-readers-gate` turns it off.

### Reach is what belongs to the thing being worked on (2026-12-28)

"Every place the record appears" was read as "everyone who sees the record". `study-before-build.md` § 3 now takes a place only when the change is that person's business there, and `code-reviewer`
reports a change made for a person it does not concern, as it reports a missed place.

### One page per subject (2026-12-28)

A study of one install found pages that held one subject under two names; each one costs a line of every session's listing, and the reader of the first is not told of
the second. Each pair was read again for any project, not for that one: five were one subject in one pack, and are one page now. 235 skills became 230.

- `alert-audit` → `alert-rule-lint` §10 to §14 (`references/alert-history.md`); `memory-leak-hunt` → `memory-growth-scan` (`references/live-hunt.md`);
  `navigation-speed` → `routing-scan` N1 to N8 (`references/between-pages.md`, its script beside it); `diagram-sync` → `doc-drift-scan` §15;
  `parallelize-independent-ops` → the backend pattern `parallel-io`. What only some runs need sits in a file opened for it.
- **The diagram check runs.** It was a command to copy; it is a lane of `doc-drift-scan.sh` now, and finds both stale boxes of the `doc-drift` fixture.
- **Installs are led to the new page.** `_agent-merge-map.json` has a `skills` list, and `retire-merged-agents.sh` reads it on `--refresh`: an unedited copy, folder or old flat file, moves
  to `.claude/backups/retired-skills/` behind a one-release redirect; an edited one is kept and reported with its new page. Earlier skill merges left the old copy in place, unsaid.
- `lint-dispatch-graph.sh` D2 refuses a retired skill's name, as it did a retired agent's.
- **Left apart, on purpose:** pairs that sit in two packs, since each pack installs without the other (`a11y-quick-check`, `characterize`, `state-transition-scan`, `api-security-reviewer` and
  others are the only page of their subject in some installs); pairs where one writes and the other only reads (`slo-audit`, `schema-consistency-audit`); and agents whose merge
  waits for its measure in the merge map.

### Work asked for in plain words ends at the same readers (2026-12-28)

A session given a card's command sent the right specialists; one given plain words sent general agents, and a tool with no agents sent none.

- `card-file.py team --base=<ref>` needs no card and no size: it reads both from the branch's files, and says so. On 18 cards with a written
  size it gave 16 the same one. It tells a tool that starts no agents to open each page itself.
- The rules block every tool reads (`AGENTS.md`) names that command, and where an agent's or a skill's page is.

### The gates run in four parts, and the hook fixtures once (2026-12-28)

- `quality-gates.yml` runs its 91 gates on four machines side by side; it was 24 minutes in one line. A gate that names no part runs in all
  four, one that names a part nobody starts is refused, and the job `gates` is green only when every part is.
- `verify-fixture-counts.sh` reads the log of the same commit's hook run (`HOOKS_RUN_LOG`) instead of running the three minutes of fixtures
  again to count them. Without a log it runs them, as before.

### Who calls whom, in one picture (2026-12-28)

- README § *Who calls whom* and `assets/who-calls-whom.svg`: command, agent, skill, script, what is read before the work, and the hooks around it.

### What is installed and not used is told by itself (2026-12-28)

The person had to notice that the skills were hardly opened. Every page had been read and mended; whether any work used it had never been
counted. In one project's fourteen days: 27 of 73 agents ran, 58 of 157 skills and 147 of 284 pages were opened.

- `workflow-measure.py` prints what is there, what was used, and why the rest was not: **passed over** (a part that names it ran and did not open
  it), its caller never ran, or nothing names it. Work on the instruction pages themselves is left out, or it would count as use.
- `/review-workflow` 1.3.0 answers for a fifth goal, in use. Each idle part is made to work, called by its specialist only, or hidden.

### Thought through as a specialist would, and no question that is already answered (2026-12-28)

The person had to point: "what passed must not run again, at every test level", "the marks of the older years too", "did you look for the
answers first?". An ask was done to its letter.

- A card says `Goal:` and `Better:` before its code, and `card-file.py ready` refuses it without (cards started from 2026-12-29); `plan-critic`
  opens with the same question, as each specialist the change touches. The always-loaded rule says it for work with no card, with its limit:
  what the goal does not need is named, never built.
- Rows added or copied are compared with the older rows of the same thing. One project copied a year from a year that lacked 59 marks the years
  before it had, and 195,772 records were mended after.
- The second reader was told that a rule answers "a case it names", so a general rule came back as open. It now answers every case its words
  cover, and a sentence written for a sibling case is a fourth verdict, `leans`: built that way and told in one line, not asked.
  `questions-check.py` refuses "it is not mentioned" as a reason.
- `questions-gate.sh`, new: a file that asks questions is not sent, nor posted on a card, without its record. The rule had been written for five
  days and was skipped on the day's reply: its eight questions became three when the person asked.
- **No tail.** What a change touches was answered before the code, from the names the author thought of, and nobody looked again after it. A
  project's `reached` command in `.claude/testing.json` now reads what the branch really changed, and `card-file.py check` refuses a card that
  does not name a part of the product the code reaches, or says "changed too" with no line or test to show. Tried on six finished cards: it
  found by itself the outside API that one of them had left behind.
- A tester's remark is a report, not an order: seen on the record first, and answered with the right steps, no code, when it breaks no line of
  `Done when`. One card came back because the page of saved sheets was read as the sheet.
- `/review-workflow` 1.2.0 answers for a fourth goal: how often the person had to point.

### The test lane reads a file named by a variable (2026-12-28)

`F=a.spec.ts; npx jest $F` was refused as a full-suite run, and the command was typed again. One project's refused commands of a week, put
through both versions: 48 of 363 now pass and none that passed is refused. A name set to plain text earlier in the command is now read as that text; one set by a command (`$(...)`) or holding a folder is
still refused, and a runner held in a variable, which used to pass, is now refused. `--version`, `--showConfig` and `--listTests` run no test
and pass.

### A wait is one call, and the measure sees the agents (2026-12-28)

`workflow-measure.py` counted waiting in the main sessions only: 7% over a week in which the agents waited with a `sleep` for 135 more hours.
It now has a table for every session and agent: that waiting with its share of the tokens, results cut for their length, and commands zsh
stopped on an unquoted pattern (149 hours in 3,553 calls and 6% of the tokens, 3,318 and 4,044 in that week). `agent-fanout.md`,
§ *A lane of its own*: a run that ends within ten minutes is one foreground command, never a background run looked at every few minutes.

### One builder, one piece (2026-12-27)

`agent-fanout.md`, § *Builders of one change write*: pieces that need nothing of each other get a builder each, a builder reads by range, and
the round that fixes a review's findings goes to a new builder. Measured: the builder, not the specialists, was 60% of a card's tokens. Two
finished pieces built again blind, a builder each: 24 minutes to 8, 2.5 to 2.25 million tokens. The first build also ran the wide checks,
which the joined check now runs once. The new builder for the fix round is reasoned from the cost of one resumed turn, not yet tried.

### A workflow review answers for three goals (2026-12-27)

`/review-workflow` 1.1.0: accuracy, speed and tokens are told together in one before-and-now table, a review may leave one goal by name to the
next, and none is raised by quietly lowering another or by dropping a stage. The reason: bringing the specialists back raised what is caught
and halved the slowest reader, and the tokens went up on the same card (about 3.7 to 6 million) while the report said "about the same".

### What a change touches picks its team, and somebody opens the product (2026-12-27)

The road for an ordinary card had shrunk to one or two readers, chosen from memory: on one project, performance was read twice in four days, tests
never, and no agent had ever opened a change in a browser. Who looks at a change is now printed by a script from the files it touches
(`card-file.py team`, `templates/snippets/change-team.md`): each specialist gets its own files, all are sent at once, one round of fixes follows,
and `card-file.py check` asks for a line of each, so none is left out in silence. On a large change a file has one reader for its logic. The new
`app-tester` (delivery pack) walks the product as its users while the others read the code. `/add-feature`, both `/fix-bug`s and
`/review-changes` use it. A card started before 2026-12-28 is not asked. A size or a kind it does not know, and a base with no change, are
refused; a deleted guard is still read; `money, permission — <what>` is both; code whose name opens with `test-` is code.

`performance-reviewer` had no questions of its own, only the lens a brief named, and stopped when none was: it now carries its list.

Tried blind on three finished cards. On the two whose faults were known, the first pass missed two of six, both cleared by a reader on a check that
does not hold; `code-reviewer` and `domain-model-auditor` now quote what stops a fault before they clear it, and the same readers then found both.
A tester given the project's own kit (`"walk"` in `.claude/testing.json`) starts from it instead of writing one.

### A card passes its own check before it is joined (2026-12-26)

Nine cards took 2 h 29 to reach staging. The last three red runs were small fixes pushed on a card while its batch waited: the card's own check
says such a fault in a minute, and the joined test said it after 5 to 17. `join-cards.py` now runs `testing.json` `card` in the card's worktree
before joining it, when that worktree is here and `cardPassed` does not already say yes. A project without the two commands changes nothing.
Every red card is named in one round: the first real batch met its second red only after the first was mended.

### A money card's later cases are tried before the review (2026-12-26)

One measured card took 1 h 56: 21 minutes of code and 80 after it, and 44 of those went in rounds of "the reader finds a case, it is mended, the
fix is read". Every one was a thing that happens to a figure after it is made (an edit, a second copy, a store sending the order again, a part
delivery), and the plan had called them "unchanged". A card whose `Sensitive:` is money now has `## Tried`: a line for each later case with the
test that does it, or `cannot happen: <why>`; a project adds its own (`tried` in `.claude/task-flow.json`). `card-file.py tried <file>` says what
is missing before a reader is sent (`tried --branch`: the card of this branch, for a project's own check), and `check` asks again before the PR. No other card
gains a line, and a card started before 2026-12-27 is not asked.

### The reviewer's questions are answered before the code (2026-12-25)

On three measured cards the readers found 20, 29 and 37 things after the code was written: a case nobody handled, a rule worked out a second
time, a door nobody named. The questions they asked were on the reviewer's page only. A card's file (`/task`, `/add-feature`) now has
`## Before the code`: the one home of each rule, thirteen cases (a project adds its own, `cases` in `.claude/task-flow.json`), cost, access, the
simplest way, the sibling of each new file. A small card answers two lines, a line-sized one none. `card-file.py ready` refuses the code of a medium or
large card with one missing, and `plan-critic` now reads a medium card's plan too, before the code; the reader after it checks the code against
the answers. A card started before 2026-12-26 in the older shape still passes.

Two optional commands of a project, in `.claude/testing.json`: `rulesFor` prints its rules on the files a card names and the room left in them, and `ready`
shows it; `touches` prints who else reaches or does what the card changes, `card-file.py touches` writes the lines in the file, and `ready` waits for an answer to each.

### The way of working is reviewed by one command (2026-12-25)

A person had to notice each slow or repeated thing and ask for it. `/review-workflow` measures the last days from the sessions' own
records, finds why, fixes it, and keeps one row per review. `scripts/workflow-measure.py` does the counting: over two days of one
project it showed 37% of the time in tests, and 123 tests that went red in more than one session.

### A big cost is asked why (2026-12-25)

A project's test run was measured at 6 GB and its queue was taught to wait for 6 GB; nobody asked why it took 6. The cause was a worker
count the runner ignored and workers with no heap limit: cutting both halved it. The task rule now says so in one line.

### A card's PR waits for its own check (2026-12-25)

Nothing stopped a session from opening a card's PR with its check never run, or run before its last commit. A project that names
`cardPassed` in `.claude/testing.json` is asked by `card-file.py check --base`, which `card-record-gate.sh` runs on every card's PR.

`join-cards.py` asks for the pairs to be read while the joined test runs, and lost them when that test ended: it now reads its record
again before each write. An open joined PR gets its text written again.

### The plan comes before the code, and cards are joined by one command (2026-12-25)

Three real cards were timed from hand-over to end. Two had no committed plan before their code, and joining them took longer than any of
them: the target was left out of the pair read, and a test's last parts never ran.

- **`card-file.py ready`** refuses code before the card's file holds its lines, its reach, its plan and its answers; `check` refuses a
  card whose code was committed first. `times` reads how long each stage took from the commits, so nobody types it.
- **`join-cards.py`** takes the target and the release branch in, merges in migration order, settles generated files, names the pairs to
  read while the joined test runs, and opens one PR. `card-record-gate.sh` refuses that PR while a pair is unread or the test has not passed.
- **`test-lane.sh`**: first come, first in, and each run records how long it waited and how long it ran.

### A card's session that never began is told (2026-12-25)

`card-sessions.py open` printed an id, and `claude agents` listed it as working, but the session had no process and no transcript. The wait
would have lasted for ever. `wait` now ends on such a session two minutes after it was opened and says to open the card again.
It also tells a finished session at once: one listed as working with nothing left to run was told only after 20 silent minutes.

### A batch is read beside its target too (2026-12-25)

Each card is built and reviewed on `branchFrom`, so nobody read it beside what the integration target already holds. A card that keeps a
store's order as it was sent met a target that first fills the order's variant ids, and lost the staff's edit again; both were right alone.
The pair read before a batch merges now counts the target as one more branch.

### Every instruction file read again, one by one (2026-12-24)

Fourteen readers read every page whole, outside the archive: agents, commands, skills, rules, patterns, domains, snippets, phases and docs.
Each was held against the scripts it names, its neighbours and one real project. About one page in six had something wrong.

- **Commands that could not run as written**: shell variables never set, a pipe read inside an unquoted value, files under names nothing
  writes, a clean tree asked for while the audit's own report was uncommitted.
- **Scanners that answered wrongly**: scripts that ended red with nothing wrong, two finops scanners blind to a tool held in a variable, and
  `--help` crashing in some thirty scripts. Eleven code scanners now skip what git ignores: old copies of a project were read as the project.
- **Examples that would fail in production**: a form that burned the user's key on a conflict, a notification sent twice, an expiry job with no
  tenant, a webhook whose signature could never match.
- **Five patterns were never installed**, because a page of the same name came first. They have their own names: `webhook-receiver`,
  `tenant-context`, `tenant-data-access`, `event-store`, `table-partitioning`. Check 11 of `validate-pack-consistency.sh` now refuses two
  patterns of one name.
- **103 topics listed sections their pages no longer have**, so a new project was given empty ones. The lists follow the pages.
- **`session-start.sh`** hides closed drift, counts from the eighth day, and names the command that empties the queue. `statusline.sh` shows
  the context used again.
- **`lint-skill-budget.sh` fails when it read nothing**; `gen-memory-catalog.py` and the ownership guard know `docs/decisions` and `docs/adr`.

### A large change is read by two, and the reviewer fills four rows more (2026-12-24)

A finished large card was built again and read blind, by the page before and after. One reader covered about 60% of its 390 files.

- **`/task`: a large change goes to two `code-reviewer`s side by side**, one with named areas, the other with every other file. Both
  halves were read whole in the time one reader took for its 60%.
- **`code-reviewer` fills a row** for each figure a moved or folded record held, each exception a new rule makes (in numbers: held,
  sent one more, nothing given back), each caller that sends its input in parts, and each writer still holding a page opened before.
  Readers of what a change removes are searched first in the files the diff leaves alone.
- **`/task`: a card that replaces a rule changes the older tests that hold the old one.**
- **Measured on that card**: of five faults known to have passed the first review, the page before found one and this one four, plus two
  nobody had seen. Still missed: a count filed from a page opened before the change.

### Type checks take turns, and one card's checks repeat less (2026-12-24)

One large card took 290 minutes, more than a third of it its own checks. Nine type checks ran at once from sessions side by side,
the machine's swap filled, and a one-minute check took fourteen.

- **`test-lane.sh` queues a type check** (`tsc`, `vue-tsc`, a `typecheck` script), and any short check started with
  `CLAUDE_TEST_LANE_SHORT=1`, in places of its own (`CLAUDE_TEST_LANE_CHECKS`, default 2). It never waits for a suite.
- **`/task`**: several test files are one command, and the branch for a second target is merged once, after the review.
- **`code-reviewer`** asks what a record carried when it changes kind: three readers had missed the stock's worth.
- **Builders of one change write, and one check runs** (`agent-fanout.md`, `/task`, `/add-feature`): on the same card four
  builders spent more time running tests against each other than writing, and the joined check then ran those tests again.
- **`post-edit-check.sh` skips the linter where `testing.json` names a `card` check**, which lints every changed file once.
  Started per edit it took 6 to 12 seconds each time: 22 minutes over the 208 edits of one large card.
- **`/task` and `/add-feature` run the whole-tree rules when the first slice exists**, so a rule is met before the rest is written.
- **`/task` walks the card's own steps in the running app, also when only the server changed, and `code-reviewer` fills a row for each reader
  of what a change removes** and each other writer of its rows. As a question the same check found nothing; as rows to fill it found the export. A card built again in 32 minutes, for 3 hours the first time, passed 214 of
  the first build's 219 server tests; it missed an export of an emptied group, which would have held every order, and a stale open screen.

### Every instruction file is shorter, and finds more (2026-12-24)

The Markdown under `commands/` and `templates/` went from 4.0 million words to 1.4 million. Each of the 23 packs that audit
or build was run on whole test projects with known faults planted in them, beside its old version and beside plain Claude.

| Share of the planted faults found, mean of 23 packs | |
|---|---|
| Plain Claude, no pack | 83% |
| The old packs | 90% |
| The new packs | 96% |
| On a project no writer had seen (8 packs): plain, old, new | 85%, 95%, 99% |

No pack is below its old score. The test projects were also used to tune the pages, so the unseen project is the fairer number.
`/review-changes`, three runs each: 61, 70 and 87% before; 96, 96 and 100% now, at about 30% less cost.

- **An audit page holds the fault classes as one-line questions**: read freely first, then ask each file every question,
  then try to refute. One reader does it; the detectors are opened for proof, no longer sent in a crowd.
- **A page says what to do; the detail sits in `references/` and `scripts/`**, opened only when needed.
- **A project's facts are written once.** Setup used to paste one 380-word block into every installed file. Now a file gets a
  block only when its own subject is in the code (Rule 7).
- **`scripts/check-file-words.py`** holds a ceiling per kind of file, so they do not grow back.
- **No card waits for the wide test**: it runs once, at the end, on all the ready cards joined, or when the person says test.
- Fixed on the way: the migration validator refused every frontend audit (its Section 0 reader ended on its own heading).

### A card is one page, one file, one review (2026-12-23)

Measured on seven cards: 42 minutes before the code, 67 on it, 198 after it; 59,000 words of instructions a session, and 9 to
13 files a card. Of 113 important faults the reviews of nine cards found, the tenant, architecture, performance and
lifecycle reviewers found none, and the record that proved every step found none in the product.

- **`commands/task.md`** (2.0.0) is one short page: understand, plan, code, one review. The rest moved, whole, to
  `templates/snippets/task-full.md`, opened a section at a time. A word budget in its test keeps it short.
- **One file per card**, from the refine to the end. No study, design, review or run file beside it.
- **Size is what a change reaches** (line, small, medium, large), never its line count or a word in a file's name.
  **Sensitivity is separate:** a changed money figure, permission or schema adds one specialist reader.
- **One review, one look at the fixes.** No rounds until clean.
- **`card-file.py`** reads the file before the PR and the review move (`card-record-gate.sh`). The run record and the whole
  panel are the full path's, on a person's word (`--path=full`), and of cards opened before.
- `card-paths.md` is gone: the page holds the sizes.

### The tests of a card are written faster (2026-12-23)

Timed on three watched cards: the agent that writes a card's red tests took 57 to 71 minutes, and more than half
of it was waiting on commands: a whole type check from nothing after each edit, and files run one by one in a loop.

- **`test-engineer`**, **`implementer`**: one command per package for all its files, packages and type check side by side.
- **`test-level.md`**: a project's type check goes on from its last run (81 s to 9 s measured), and where not to turn it on.

### Two checks answer for the card in hand (2026-12-23)

- **`standards-check.py --changed`** kept every natural key of a table that any changed file named, so a card
  stopped on five columns it never touched because a query or a test of it held the table's name. Only a changed
  file that shapes a table (a migration, DDL) brings the table's keys now.
- **`test-integrity.py`** listed the acceptance contracts through git, so a project that ignores `ai/runs/` had
  each declared snapshot change reported as undeclared. It reads them from the disk, as `behavior-diff.py` does.
- **A card's session leaves its worktree** to the session that opened it, which reads the card there and removes it.
  A finished card's run folder, reviews and red run went with the worktree, so the run record could not be checked
  again: sessions kept copies of the folder in the card's record, and the copies failed the closure check.

### A card is marked as started when it starts (2026-12-23)

`/task` moved a card to its `start` list after the plan was written, and a resumed card went back to its
origin list, so the board showed two cards as waiting while their sessions built them. The move now comes
before the branch and the plan, and at once when a parked, returned or woken card goes on.

### The session that builds a card is opened, waited on and answered by a script (2026-12-23)

A dispatcher did three things by hand from a recipe, and each failed once with no word: a card that had
ended was waited on for 2 h 42 min because its label still said `working`; a session resumed while it was
going down became a copy; and what a card's session is told was retyped each time, and differed.

- **`card-sessions.py`** `open` · `wait` · `last` · `resume`. `wait` reads the transcript beside the
  label; `resume` stops the session and waits for its process to go; `open` holds the one text a card's
  session starts from and writes its id in the brief. `/task` § *Each card in its own full session* calls it.

### An older card comes back, and a reviewer sets a variable (2026-12-23)

Found by counting what the guards refused on eight watched cards.

- **`requirements-check.py`**: a card built before this check came into the project has no first dispatch
  at the fork point, so on its return from the tester its PR was refused for good. Its earlier code is now
  accepted when every commit that changes product code is older than the check's own first commit on
  `branchFrom`; one newer commit made by hand is refused as before, and the whole diff is still reviewed.
- **A test's data file (`*.test-data.ts`, `*.fixture.ts`) is a test file** to the same check: written with
  the failing test, it was read as product code that came before it.
- **A review whose text has braces of its own is saved** (`refract_records.py`): "the key is `{ id }`"
  before the record made it unreadable, and the reviewer was sent to work again.
- **`judge-guard.py`**: `export PATH=…; <test>` is allowed as `PATH=… <test>` always was (22 of the 46
  refusals), and `mkdir` in a scratch folder. A path that climbs out of one (`/tmp/../`) no longer
  counts as scratch.

### A guard sees a dangerous line in a long text (2026-12-23)

`guard-destructive`, `guard-irreversible` and `secret-scan` let a text of more than 64 KB through when
the line they refuse stood near its top, every time; a short one got through now and then on a loaded
machine, which is how two fixtures that fail only under load showed it. `printf … | grep -q` ends the
writer as soon as it matches, and `pipefail` turned that match into a miss.

- **Six hooks drop `pipefail`** (those three, `inject-path-rules`, `module-boundaries`, `verify-gate`);
  none of them read a pipeline's status for anything else.
- Three long-text fixtures hold it: they fail on the hooks as they were.

### A review is read once it is written, and never an earlier one (2026-12-23)

One card's record, compared with its reviewers' own transcripts, held two reviews that were not the ones
returned: the hook started before the hand-back was in the file, found the reviewer's report from its
previous dispatch and stamped that as today's. On a first dispatch it found only the brief, which names
the schema too, refused it to a reviewer that had already ended, and told nobody.

- **`persist-review.sh` and `persist-verdict.sh` wait for the report**, up to 5 seconds, and read only
  what the agent said since it was last sent to work (`refract_records.py` `reported`). A reviewer that
  returns nothing is recorded as such, as before.
- **A sealed contract does not hold a tick** (`task-file.py`): the lock, the evidence and the run folder
  are written beside a step by the hooks, and are not the step's own work.
- **`plan-critic`'s class is `wont-no-trigger`**: with its apostrophe the schema refused the whole review.
- **`run.schema.json` admits `by: brief`**, which `ask-policy.md` § 8 has a T3 run write.

### A card does not wait for a person overnight, and is not reviewed eight times (2026-12-23)

Four cards ran unattended. Three finished their code and stopped until morning, because a review found a
test to add or repair and only a person could open the lock. A fourth was reviewed eight times over, 47
dispatches in five hours, because each small fix brought the whole panel back.

- **`lock-acceptance.sh --amend`**: a session adds, tightens or repairs a locked test by itself.
  `test-engineer` alone edits; the re-seal refuses a case, assertion or criterion that went and a case
  switched off, and prints each changed expectation; the lock counts again (`--check`, `gate-check.py`
  G0) only once `test-reviewer`, stamped by the hook after the re-seal, leaves no IMPORTANT finding on
  it. Dropping or loosening a test stays a human act, listed once at the end.
- **The contract is read before it is locked**: `@test-reviewer` at `/add-feature` P5.
- **What the person approves is looked for in the study** (`study-before-build.md` § 4, § 6): every
  sentence a screen can end in, every migration, every saved figure that will differ, and what an old
  record gets the first time the new action is pressed on it.
- **More than one card is tested once, joined, without asking** (`/task`): a defect is fixed in its own
  card's PR. It used to ask one line per batch.
- **Two rounds, then one reader** (`card-run-record.md` § 5, held by `requirements-check.py`): findings
  are fixed together; from a reviewer's second round on, a later `code-reviewer` carries it. The
  reviewers of `tenant`, `schema`, `security` and `money` still read every later change to their area.

### A session per card by itself, and what is settled before production (2026-12-22)

A person who agreed to one session per card still had to type `--sessions`, and a batch started without
it was built in one session, card after card. And a change that moves a saved figure was told in a
report, or not at all, and met on release day.

- **A call that builds more than one card opens a session for each**: `/task next --drain`, several
  refs, or the batch `/task refine` prepared. The calling session understands, opens, checks and reports.
  `--here` builds them in this session one after another; `"sessionPerCard": false` in
  `.claude/task-flow.json` makes that the project's way, and `--sessions` then asks for sessions in one
  call. A single ref is built where it is typed. Without `claude --bg` the cards are built here, and the
  first line says so. The words of the call that apply to a card go to its session.
- **`## Before production` in the task file**: what the person settles before a customer meets the
  change, each note with an example in numbers, a count, a proposal and an answer, or `None: <why>`.
  `task-file.py check --stage=close` refuses a file planned from 2026-12-23 on without it, and a note
  missing one of them; an `open` note closes. `task-file.py report` asks the waiting ones, and
  `--stage=release` refuses while one is `open` or `hold:`; `/release` runs it as G-R8.

### The card gate is quick, and reads a file being written as text (2026-12-22)

`card-record-gate.sh` runs before every Bash command. An ordinary one, a long commit message or a file
written from a heredoc, could hold the session for minutes; and one that only quoted `gh pr create` in
the text it wrote was refused as if it opened a PR.

- **The time grows with the length alone.** On macOS bash itself took minutes to drop the quotes of a
  57 KB command, before anything was matched. After it, three patterns tried every way to split the
  text, so each wrapper in a row (`env -i xargs -n 1 …`, `op run …`) nearly doubled the time. They are
  now read one word at a time, each place once. A command never joins the line under it any more, as in the shell.
- **A heredoc is text when no shell reads it.** For `cat`, `tee`, `python` and `node` its body opens no
  PR; a call in it that runs a command (`os.system("gh pr create")`, `execSync(…)`) still does, and so
  does a body read by a shell or piped to one.
- The slow shapes are tests with a limit of 20 seconds each; at the limit the hook and its children are
  stopped.

### What the first card built after the refine got wrong (2026-12-22)

One card the tester had sent back was built with every step watched. Its code was right; six steps
around it were caught by hand.

- **A returned card's study reads the tester's own record.** The study closed with "cause unknown" while
  the record was readable. A brief whose origin is a `fixLists` list needs a `returned:` line: what that
  record shows, or why there is none (`task-file.py brief`, and again at the close). The list is found
  however the header names it: `origin list: Fixing`, `origin: Approved (now in Fixing)`.
- **A card does not close without its release record.** `task-file.py check --stage=close --record` refuses
  a task file without the Actions, Gaps or What already exists its requirement list holds. The copy step
  existed; nothing noticed when it was skipped.
- **A project's `closureCheck` can read the card's branch.** `card-record-gate.sh` runs it in the main
  checkout with the key alone, so a check of the built lines or the release record read the wrong tree.
  `<worktree>` in the command is now the card's worktree.
- **An old pull request says what is built now.** A returned card whose PR was opened before its
  last return and is not finished closes only once `pr text:` is dated from that return on. `pr:` says
  which: `(main, opened <date>)`, `(main, merged)`.
- **A new worktree gets the ignored files its tests need.** `envFiles` in `.claude/testing.json`, copied
  by `test-level.py set`; it refuses a file git does not ignore.
- **A tooling change that touches a test runs the level.** A new spec broke a project's count of spec
  files on its main branch, and the next card found it.
- **The second reader compares with the base** any expectation about something the card does not name. A
  test had pinned a defect for two other stores.

### A question explains itself before it goes out (2026-12-22)

The rule was prose: `/task` and the study said a question tells what happens now, with an example and
the options. Nothing held it, and a refine run wrote two questions with neither, and briefs that said
"as today" to someone who does not know what today is.

- **`questions-check.py` refuses a question that does not explain itself.** Three new lines in
  `questions.md`: `today`, `example` (with a number) and `options` (two or more, one recommended).
  "As today" («زي النهارده») is refused in any part of a question that goes out. The three print under
  "May be sent", so the comment on the card is copied from what was checked. A question the second
  reader answered needs none of them. A `questions.md` written before this and not sent yet gains the
  three lines first.

### What the first watched refine run got wrong (2026-12-22)

Fourteen cards were refined and every step watched. The second readers found real gaps in every brief
they read, some of which would have stopped the build or brought the card back; the rest below was
caught by hand.

- **Every brief has a second reader, and the run proves it.** `task-file.py brief <folder>` refuses a
  brief with no `second read:` line, a status `askPolicy` does not allow (`awaiting approval` under
  `plan: no`), a `requirements: list` with no list, and a person's name, email, phone number or key in
  any `.md` of the card's folder. Findings are closed in the line they are about, never appended.
- **The list's shape is checked when the study ends.** `requirements-check.py <list> --study` allows
  what only the build or an answer closes and refuses the rest; a project with its own list shape names
  its check as `studyCheck`. An empty `Design elements` section is refused.
- **"Answered" means this question was answered.** A sentence about something beside it is an
  inference, and the question stays open.
- **A decision of ours never widens a card over a recorded rule**; it is not built, and is named as our
  addition.
- **The study says who decided the line it changes**, lists every new string and migration in the brief
  (`To approve`), names finished work the tester never received (asked of git, never of a note),
  stops at the list when the card asks for an explanation, and marks a card another card replaced
  (`replaced by <key>`).
- **A batch over four cards is split one way**, and the card's end is told to the person, not only
  written on the branch.

### A user story is written rules first, one way everywhere (2026-12-22)

A story written as prose cost four rounds before its readers agreed on what it said; rewritten as
numbered rules, with cases and criteria that follow from them, it was confirmed point by point. A
second reader then found, in the next story, rules no criterion checked and sentences about today the
code did not support.

- **`templates/snippets/user-story.md`** (+ project copy): study every door in the code; rules first,
  one sentence each, numbered, the added or changed ones marked; cases with names and numbers;
  criteria that each name their rule; what is left asked once; a reader who did not write it; the
  card's own text kept; an answer goes back into the rules the same day. A project's own
  `.claude/templates/card/story.md` adds its language, skeleton and kinds of record.
- **`/task` 1.18.0:** a card that holds a story is written by it (§ *Add mode*), and so is the story of
  an existing card when the person asks (§ *Refine mode*).
- **business pack 2.6.0:** `/analyze-task`, `/expand-task` and `@business-analyst` write the `Rules`
  section; a rule with no criterion halts the spec.

### The card chain holds at the PR, tests come first, and someone else verifies (2026-12-22)

A lifecycle audit traced one card through `/task` on an installed project and found the checks it
relied on ran only when the model chose to run them.

- **The gate runs every close check.** `card-record-gate.sh` ran the run record alone. Before
  `gh pr create` and the move to the review list it now also runs the list — the project's
  `closureCheck` with the card's key, else `requirements-check.py` on the record folder's list —
  `task-file.py check --stage=close`, and gate-check (a non-shadow FAIL recorded for the worktree's
  HEAD, or G0 in any mode), all inside one budget, `REFRACT_CARD_GATE_TIMEOUT` (240 s, at most
  280 s, under the 300 s `timeout` its wiring now sets): a check still running at the end refuses.
  A PR whose branch or title prefix (`[KEY-1] …`, `KEY-1: …`, `feat(KEY-1): …`) names a card of the
  configured provider with no record folder is refused; the body is never read, and a PR naming no
  card passes. A card merged into the base or checked out nowhere is not checked. gh counts only where
  a command can start, so a commit message, an echo or a grep pattern naming `gh pr create` never
  holds work on the card; a PR is caught in any form an ordinary shell command takes — gh by any path, escaped, quoted or through `$GH`,
  inside `bash -c`, any whitespace, a `\` line continuation, `gh pr --repo x create`, `gh api
  …/pulls` with fields (attached or not) or POST, GraphQL `createPullRequest`, curl — not deliberate
  evasion (a shell function wrapping gh, a script, a python subprocess), which it does not chase.
  `/task` moves no card on a gate-check FAIL.
- **requirements-check record 10.** A `red` stage — the failing run of the new tests before the code,
  found in `.claude/evidence/test-runs.jsonl` — for `/fix-bug` and `/add-feature` above T0; at the
  same tiers the verifier's acceptance verdict, stamped by `persist-verdict.sh`, PASS and fresh; the
  a11y area held by `ux-reviewer` (now with a `refract/findings/v1` clause) where ui-ux is installed.
- **The red run is the card's own test.** The `red` stage's `cmd` names a test file of the card's
  diff; a documentation or configuration change says `red: n-a — <reason>` in `run.json` instead,
  listed on the PASS line (refused on a change that runs code).
- **Verification is off until wired, said loudly.** The refresh prints `VERIFICATION IS OFF` while
  `persist-verdict.sh` is unwired; a verifier sent back once and still without a verdict is recorded
  (`verdict-not-persisted.json`, the run INCOMPLETE, an earlier `verdict.json` moved to
  `verdict.superseded.json`) instead of looped.
- **`askPolicy.tierGates`** (`human` default | `brief`): under `brief` the approved brief and
  plan-critic stand in for `/add-feature` T3's H1 and H2, listed as one `gate` decision; H3 and H4
  stay human (`ask-policy.md` § 8).
- **The Stop gate sees committed work — this session's.** `verify-gate.sh` gates the source commits
  this session made (after the HEAD of its first edit in that checkout, which `record-edit.sh` now
  records) until a gate run verified that HEAD (`refract-verified-head`, per worktree); a branch left
  red by earlier work never holds a session that made no commit on it. The stop that follows a block
  (`stop_hook_active`) exits 0.
- **Routes to opt-in packs name a fallback.** `/do`'s table tags each pack and states the not-installed
  rule; `/optimize` and `/add-feature` name theirs; `lint-command-routing.sh` check 5 refuses a new
  unguarded route (78 older pointers baselined with a reason).
- **Hook false positives.** `guard-irreversible.sh` no longer reads a literal commit or PR message as
  a command — a single-quoted value outside double quotes and unquoted heredoc bodies, and the body
  of a quoted-delimiter heredoc whose consumer is `cat` or a git/gh `-F -` message, with no pipe or
  `>(…)` after its `<<` and, inside `$(…)` / `<(…)` / backticks, going to a git/gh message flag —
  while a double-quoted value, an unquoted heredoc (whose `$(…)` and backticks the shell runs) and a
  heredoc fed to anything else (`| bash`, `eval "$(cat <<…)"`, `bash <(cat <<…)`) are still read; `pre-edit-guard.sh` refuses only the hooks that run
  (`$CLAUDE_PROJECT_DIR/.claude/hooks/`, `~/.claude/hooks/`, compared by inode on every existing
  ancestor of the lexical and the physical target, `~/` expanded), not every path holding
  `.claude/hooks`; `judge-guard.py` lets the verifier run `pnpm --filter … test`, `pnpm typecheck`/`lint`,
  `gh pr diff`/`checks` and `gh pr view --json <fields>`; `gate-check.py --help` prints its usage.
- **The edit ledger is bounded:** `.claude/evidence/edits.jsonl` is trimmed past 1 MB to the last 30
  days and at most 10,000 lines.

### The install audit stops reporting what no action can clear; a direct run's decisions are checked (2026-12-22)

`audit-setup.sh` run read-only on an installed NestJS monorepo still raised errors that were Refract's
reading, not the project's state: C2i 2 (4 on a fresh worktree of it), C2w 2, C2y 33. Each one
either had no action that could clear it or pointed at the wrong thing.

- **C2i — a registry and a runtime log are not unwritten knowledge.** `ai/declared-idioms.md` and
  `ai/features/_index.md` are empty until their first row, and byte-identical to the template is
  their correct state; the hook logs `ai/dynamic/session-log.md` and `changelog.md` are gitignored and
  start from the stub in every new worktree. A registry now declares itself in its header
  (`<!-- refract:registry … -->`, written by the installer with the four baseline templates), and
  C2i reads the marker from the baseline source, so a copy installed before the marker is recognised
  too. A file the project's git ignores is skipped. Both are counted on the ok line;
  an unmarked, tracked copy of a template is still a stub.
- **C2w — a helper another pack ships is checked for, never run blind.** `/deploy-stage` and
  `/release` (devops 2.3.0) ran the infrastructure pack's `render.sh` unconditionally. They now test
  for it, say it is absent and how to get it (`/setup-project --include=infrastructure`), and render
  with `kubectl kustomize` / `helm template` instead. C2w treats a ref the command tests (`-f`, `-e`,
  `-x`, directly or through the variable holding it) as resolved; an unguarded ref whose line names
  its owner pack is a WARN naming the pack; with no owner named it stays an ERR, which now names the
  pack that ships the helper.
- **C2y — a probe's own operands, one unit of code at a time.** Of the 33: 18 joined two inline spans
  of one sentence (a fixture count naming `benchmarks/fixtures/*` beside the tool name `rg`), 5 were a sed script or
  replacement after the pipe (`s/`, `restrictions/`), one a regex in double quotes (`react-hooks/`),
  two report examples quoting a probe, one kubectl's `job/`, two the project's own `ai/` notes. C2y
  now reads each inline span as its own unit, drops single-quoted text and double-quoted patterns,
  takes only the words after a probe command (`rg`, `grep`, `find`, `ls`, `fd`) up to the next
  `|`, `;`, `&`, `(` or `)`, skips a fenced block labelled `text`/`console`/`output`/`log`, and treats
  a probe that tests its root first (`[ -d tests ] && rg … tests/ || echo "n-a (no tests/)"`) as
  resolved. The ERR counts installed artifacts only; a probe in the project's `ai/` docs is a WARN.
  The three real ones were fixed at the source: `log-tail-method` (backend 2.7.1) finds the log file
  instead of `ls logs/*.log 2>/dev/null`, and the report examples of `assertion-strength-scan`
  (testing 2.7.1) and `memory-growth-scan` (performance 2.6.1) are labelled `text`. The harvest is one
  awk pass: bash 3.2 segfaulted (exit 139) on a shell function inside a process substitution in a loop
  over 3,107 rows.
- **`/release` reads the project's own release rule.** Where `CLAUDE.md` (with its imports) or the
  `git` block of `.claude/task-flow.json` names the project's own release flow, `/release` says so in
  its first line, names where the rule is written, refuses `--execute` and `--resume` and ends
  `Result: PROJECT-OWNED`, the way `/ship` reads the
  project's delivery rules (#10). A rule written into the pack file would be lost on refresh.
- **A direct run's end list is checked.** Under askPolicy `report: end`, a run with no task file
  keeps its decisions in `ai/runs/<id>/decisions.md`, written by instruction only (#11's known gap).
  NEW `task-file.py decisions <run-folder>` applies the task file's close rules to that file, and NEW
  `gate-check.py` G1 `decisions` (shadow, as every new gate ships) calls it for every `closed` run of a change that carries no
  task file; a change with a task file stays held by `task-file.py check --stage=close`. The verifier
  is not the place: it cannot write and has no say in the list, which is the run's account for the
  person to approve.
- `lint-setup-contracts.sh` R13 reads `.claude/skills/<skill>/scripts/<x>` as a path in the target,
  like `.claude/scripts/<x>`: quoting the infrastructure renderer made it demand the framework ship a
  `scripts/render.sh`.
- **Review round.** C2y's root test is a real test (`[ -d tests ]`, `test -d tests`), not the substring
  `-d tests` that `ls -d tests/*/` also holds; an `ai/patterns/<name>.md` a pack ships, or an
  `ai-patterns` row of the install record (`.claude/_install-claims.tsv`) names, counts as installed —
  not `artifact-ownership.json`, which says which role may write a path. C2w counts a helper as checked
  only when the same step tests it with `[ -f|-e|-x … ]` or `test -f|-e|-x …`, negated or not, before
  running it (directly or through the variable that step assigned): `bash -x`, `ls -f`, `latest -f`, a
  test of `x.sh.bak` and a test in another section are not checks.
  C2i reads the registry marker only from the baseline, as the line under the heading. G1 `decisions`
  ships in `shadow`, as `gates.json` says every new gate does. `/release` under a project rule also
  refuses `--resume` and ends `Result: PROJECT-OWNED`.
- **C2d finishes.** `audit-anchoring.sh` ran a `find` over the whole target and a `grep -r` over the
  source roots for every citation of every artifact; `-not -path` filtered find's output but did not
  stop the walk through node_modules, the pnpm store and `.claude/worktrees`. 📏 On the installed
  monorepo that was 8,812 calls for 312 distinct tokens, 2.6 s per find and up to 7.7 s per grep on a
  quiet machine, and two full audits sat in C2d for over three hours without finishing. Now one pruned
  walk builds a basename index, each token is decided once (a file cache, since the per-file scan runs
  in a subshell and bash 3.2 has no associative arrays), and the identifier-form tokens are found in
  one `grep -o -F -f` pass, a token it did not print being re-checked only over the files that pass
  matched. One verdict changes, on purpose: a citation whose file exists only under `.claude/worktrees/`
  (copies of the repo on other branches) or a `.pnpm-store/` cache is now a leak. A source directory
  named `worktrees` is still searched. Otherwise main's script and this one give byte-identical reports
  on a 40 MB copy of the project's installed artifacts (9 min 52 s → 68 s). C2d on the project: 99 s.
- Fixtures: `test-audit-precision.sh` parts D–F (22 cases, R13 and both review rounds included),
  `test-baseline-sync-advisory.sh` case J3, `tests/hooks/run.sh` 7 G1 `decisions` cases (516 checks),
  `test-anchor-citations.sh` § 20 (one walk of the target, the per-call verdicts) and § 20b
  (`src/worktrees/` searched, `.claude/worktrees` pruned).

### One setting decides when a run asks the person — askPolicy (2026-12-21)

About 360 lines across the commands, agents and snippets told a run to stop and ask: before a
technical choice, a shared-utility change, a plan, a refactor. Each was right alone; together they
kept a person at the keyboard for the whole run, answering questions the project's own rules
already settled, and a project that wanted to answer once at the start and walk away had no way to
say so.

- NEW `templates/snippets/ask-policy.md` (and its baseline copy): `askPolicy` in the tracked
  `.claude/task-flow.json` — `technical` (`decide` | `ask`), `business` (`ask` |
  `decide-and-report`), `plan` (`approve` | `no`), `midRun` (`park` | `ask`), `report` (`end` |
  `none`). It defines technical against business, every question in one batch at the start, a
  mid-run question that parks only its piece while the rest is built, the end-of-task list of the
  run's own decisions (each with why and where, to approve or send back), and the list that asks
  under any policy: data deleted, production, money moved, a live migration, a one-way door, a
  tier's human gate.
- No `askPolicy` keeps today's behaviour (`ask`, `ask`, `approve`, `ask`, `none`): the global
  commands are live symlinks, so a project that never chose does not start deciding on its own.
  `/setup-project` writes the recommended policy (`decide`, `ask`, `approve`, `park`, `end`) only in
  CREATE mode (`apply-baseline-sync.sh --apply --mode=create`); a refresh or an enhance never sets
  one — it keeps a project's own, and on a project with none its final report names the command
  that sets it, so cards in flight are never switched to a close they did not prepare for. `planApproval` still
  reads as `plan`. "ask me" anywhere in a request (a negation touching it aside), or `--ask`, asks more for that run, never less.
- `task-file.py policy` prints the policy in force (`--init [--apply]` writes the recommended one);
  `task-file.py report <file> --record=<folder>` prints the end report and writes it to the record
  folder's `decisions.md`; under `report: end`, `check --stage=close --record=<folder>` refuses a
  task with no `## Decisions` list, a question the run answered itself or a reviewer finding closed
  `decided` that the list leaves out, a row with no reason or a place not in the tree, and a record
  folder with no `decisions.md`; a step parked on a question holds only itself, and the close
  refuses while the question is still parked; it also refuses a `None` beside rows or without a
  reason, a `decided by the run` line (record folder, or a decision store since the plan's commit)
  whose backticked key is not listed, and a `sent back` verdict without `· resolved <sha>`. "Don't
  ask me" and its like are no override. `tests/task-file/run.sh` 59 → 159 checks (blocks 20–25);
  `test-baseline-sync-advisory.sh` case J (CREATE writes; a refresh with no policy writes nothing and names the command; a dry run writes nothing; a refresh keeps a project's own).
- The card run's asking lines go through the policy: `/task` (board flow, parking, the end report
  in Phase 6, `--ask`), `/add-feature`, `/fix-bug` (baseline and backend), `/enhance-ui`,
  `/optimize`, `/audit`, `/upgrade-dep`, `/do`, `plan-critic`, and the study-before-build,
  decide-before-change, interview-loop, contract-block and sibling-shape-halt snippets. The
  standard "asks the user only when / STOPS and asks the user before / halt and ask" lead-ins of 58
  pack commands and three lane skills name the policy; the always-loaded `think-simplify-surgical`
  rule points every ask, wait and confirm at it (5,995 → 5,994 of 6,000 tokens). Each line keeps
  the decision it is about; the mid-run technical stops (a first-of-its-kind shape, a gap-count
  halt, a name collision, a --max-matches cut) ask under `technical: ask` and take the documented
  default under `decide`. A target that may be production is asked under any policy. 24 packs
  bumped a minor. Known gap: a direct run's `ai/runs/<id>/decisions.md` is written by instruction;
  no script checks it yet.
- README, `docs/COMMANDS.md`, `docs/REFERENCE.md`, `docs/FEATURE-LIFECYCLE.md`,
  `docs/setup-project-cheatsheet.md` and `assets/command-map.svg` say when a run stops for the
  person; `docs/CHEATSHEET.md` regenerated.

### A project's card method comes back: every action, every kind, the gaps and what exists (2026-12-21)

An installed project kept improving the card method it got from Refract, and Refract never got the
improvements back, so the method lived in two copies. Four of them are generic and are taken here;
the project's copies can now be dropped for these.

- **The requirement list answers for every action and every kind of record.** The `Actions` table
  was judged only for the cells it held, so an action nobody wrote down (a copy, a return, an
  import) left no empty cell to find, and the rule shipped half built. A project now names its
  `actions` and `recordKinds` once in `.claude/task-flow.json`; `requirements-check.py` (record 9)
  refuses a table that neither holds each one nor names it on a `Left out: <a>, <b> — <why>` /
  `Kinds not touched: <…> — <why>` line, a name there the project does not have, and a line with no
  reason. A `Named by the card` column is not a kind.
- **Gaps and What already exists are checked, not only asked for.** `study-before-build.md` § 4 and
  § 5 asked for both; nothing read them. A gap is now a `G<n>` row with a proposal and a state
  (`decided — <source>`, `answered — …`, `asked — Q<n>`); an asked gap's question must be in
  `questions.md`, and one its second reader answered from the files is refused as asked. Every group
  of existing records holds a count (a number) and its fate. Both sections are required on a list
  started from 2026-12-22 on (Actions stays required from 2026-12-19). `Places` rows need the search
  that found them and a verdict.
- **The record is committed with the code.** `task-file.py record <file> --from=<requirements.md>`
  copies the list's Actions, Gaps and What already exists into the card's task file before `Steps`
  and commits it; `requirements-check.py <file> --change-record` checks a file that has those
  sections and no numbered lines. NEW `templates/repo-baseline/.claude/templates/card/requirements.md`
  (the list's default shape, which § 6 already read when a project shipped one) and `record.md`
  (the record of a change with no card, kept as a small task file).
- **`closureCheck`** is documented in `/task`'s board-flow keys, and the closure paragraph says the
  list check is the default and a project's own check takes over the list half only.
- **Roles, not names.** `requirements-check.py` refused `skipped — approved by the product owner`
  (its pattern rejected `the` and `owner`) while `task-file.md` demands a role in every `By`; it now
  takes a role or a name and still refuses `pending` / `nobody`. `study-before-build.md`,
  `standards-gate.md` and `/task` say `approved by <role>`; an Arabic example word in § 2b is now
  English.
- **`/fix-bug` walks the places of the thing at every tier** (backend 2.6.2 and the baseline
  command): the similar-bugs scan grepped the expression only, and Trivial skipped it by
  definition. `fix-bug-core.md` § 2 already listed the walk; the commands now run it, Trivial
  included, since a fix is one site because the walk found one.
- **`/ship`** reads a project's own delivery rules (its release, branch base, PR targets,
  person-only branches) from the project's `CLAUDE.md` and task-flow.json, and they win over the
  generic flow.
- Left, with the reason in the PR: the project's Arabic product-owner sheet (Refract's brief is that
  page), its tester-comment heading count (the check's "Not in this round" block is the source), its
  scan of working files for "not built" sentences (a record folder's review files say it honestly),
  and its `close-out.md` (every row is already a Refract snippet). Merge-decide's `paths:` handling
  was already fixed and pinned (`keep_owner_scope`, `keep_rule_loading`, 2026-12-20); run on the
  project's seven KEEP-OURS rules it keeps every block byte-for-byte.
- Review round (PR #10): the Places / Gaps / What already exists formats are read only on a list
  started from 2026-12-22 on, so a card in flight keeps the bullet shape the old § 6 allowed; the
  existing-records heading no longer catches `## Existing behaviour`; `Left out` names split on
  commas only (`cancel and reopen`); an `asked` gap is open at the close until its answer is written
  on the row, so a task-file copy is judged as its list; a line still holding a template `<…>` is
  open; a section may hold several tables; `approved by the` is open; `Actions: none — <why>` still
  answers for every action the project names; a broken task-flow.json is one line naming it;
  `task-file.py record` reads the checker's headings. `/ship` no longer holds a slot for the
  project's rules (once filled it was KEEP-OURS on every refresh): it reads them from the project's
  `CLAUDE.md` and task-flow.json's `git` block (`test-baseline-sync-advisory.sh` case J, 26 → 30).
  Tests after the round: `tests/requirements-check/` 110 → 134, `tests/task-file/` 70 → 74.
- **Upgrade: a project that wrote its delivery rules into `.claude/commands/ship.md`** (the
  `> **In this repo**` note this PR first proposed) keeps that file KEEP-OURS on every refresh and
  takes no later `/ship` fix. Move the note into `CLAUDE.md`, then delete the local `ship.md` to
  take the baseline's; `apply-baseline-sync.sh` prints that instruction under the KEEP-OURS row
  when it finds the note (`test-baseline-sync-advisory.sh` case J2).
- Round 2 of the review: only the templates' own placeholders are refused, outside code and
  quotes, on lists from 2026-12-22 on (a `<br>` or `Promise<void>` is text); `task-file.py record`
  carries the list's `started:` as `Started:` and `--change-record` judges the copy by that date; a
  list with none of the sections records nothing (exit 0); `started:` may carry a time; an initial
  approves (`A. Smith`).
- A project that already keeps its own `.claude/templates/card/requirements.md` keeps it: the
  baseline's copy differs and its hash is unknown, so a refresh reports it KEEP-OURS. Compare the
  two by hand, or delete the project's copy to take the baseline's.
- Docs: README's `/task` row, `docs/COMMANDS.md` (*Closed against its list* under `/task`, the
  `/fix-bug` row), `docs/REFERENCE.md` (the `/task` end-to-end flow gains the close and the record),
  `docs/FEATURE-LIFECYCLE.md` (a card row; the bug row walks the places), `docs/TASK-PROVIDERS.md`
  (the two keys), `assets/command-map.svg` (the `/task` line), and `/task`'s description (1.16.0),
  so `docs/CHEATSHEET.md` is regenerated.
- Tests: `tests/requirements-check/` +27 checks (83 → 110) (every action and kind, left out with and without a
  reason, an unknown name, a task-flow.json that does not parse, Places, Gaps with each state and
  both second-reader verdicts, counts and fates, the 2026-12-22 cutoff, a role as approver,
  `--change-record`); `tests/task-file/` +11 (`record`, 59 → 70).

### The docs and figures show the card chain, the guards and what a refresh keeps (2026-12-21)

Five changes merged on 2026-12-20/21 (#5–#9) changed how a `/task` card runs, which hooks refuse,
and what `/setup-project --refresh` does, and no reader-facing doc said so. Four docs still told
a reader that `--refresh` regenerates from the templates (one said it wipes first) — the opposite
of the three-way merge that keeps every project line — and `/task` was described as executing "via
`/do`", where it now invokes the routed command through the Skill tool or stops the card.

- README: a short `/task` chain (routed command → plan-critic → stamped reviews →
  `requirements-check.py` → `card-record-gate.sh`); `card-record-gate` and `verify-gate` in the
  guards table, with edits in a git worktree; what `--refresh` writes and leaves for you; five
  troubleshooting entries (the hook proposal, the card gate, `Stale install`, a reviewer with no
  findings object, a worktree `NOT verified`).
- `docs/FEATURE-LIFECYCLE.md`: Scenario C, a card from the board; `/add-feature`'s tiers are T0–T3
  (`risk-tier.py`), not trivial/standard/heavy.
- `docs/COMMANDS.md`: the REFRESH mode row and the refresh workflow (three-way merge, DEFER, the
  ledger, the settings proposal); `/task`'s dispatch, stale-install stop, run record and card gate.
- `docs/REFERENCE.md`: what a refresh merges and leaves for you; the card's chain, step by step,
  with what refuses each; a table of the guards that refuse and the way forward from each.
- `docs/INSTALL.md`, `docs/setup-project-cheatsheet.md`, `docs/TASK-PROVIDERS.md`: the refresh,
  `reviewListId`, the card gate, and two troubleshooting rows; the cheatsheet's stale "7 baseline
  hooks" and line counts.
- `assets/architecture.svg` gains a band for what each configured repository installs — the guards
  and the `/task` card chain; `assets/command-map.svg` gains the card chain beside the plan handoff.

### A card's PR and its move to review wait for a run record made in that session (2026-12-21)

`/task` Phase 6 runs the closure check itself, so the session whose work is judged also chose where
the check read Claude Code's transcripts from: three files written into a folder of its own, with
`CLAUDE_CONFIG_DIR` pointed there, passed. The record had no gate outside the session either — a
PR could be opened, and the card moved to review, with no check run at all.

- NEW `templates/repo-baseline/.claude/hooks/card-record-gate.sh`, wired PreToolUse on `Bash` and
  `mcp__.*`: `gh pr create`, a Trello REST move to `reviewListId`, or a tracker MCP move to the
  review list (`idList`/`listId` = `reviewListId`, or `status`/`state`/`transition` = the `review`
  name) is refused for a `/task` card whose run record does not hold. It runs the main checkout's
  `requirements-check.py --record-only` in the card's worktree with the hook input's `session_id`
  and `transcript_path`, never `CLAUDE_CONFIG_DIR` from the environment. A copy older than record 8
  blocks as stale. Opt out: `.claude/.no-card-record-gate`.
- `requirements-check.py` record 8: `--session=<id>` refuses a stamp whose reviewer ran in another
  session; `--session-transcript=<path>` reads the stamps under the config root that transcript lies
  in. `/task`'s stale-install check asks for record 8.
- `judge-guard.py` (via `judge-bash-guard.sh`): a dispatch to a review lens whose brief carries a
  ready-made `refract/findings/v1` record, or says "return exactly this" / "copy the following", is
  refused — persist-review stamped such a dictated object as a genuine review. The second reader's
  own template (placeholders) passes.
- `refract_records.py persist`: a verdict, findings or hypotheses record that arrives with no
  `agent_transcript_path` is refused (Claude Code gives one to every subagent); an agent with nothing
  to persist stays a no-op. `tests/hooks` and `cards.py` fixtures now carry the path.
- `test-lock.sh` (`refract_records.py guard`): reopening a locked acceptance contract from a session
  is denied — in auto mode too — with the way forward (a locked test changes only when the
  requirement it pins changed; record which in the run record and report SPEC_CONFLICT), instead of
  a permission prompt that stopped an unattended card session on a person. A project that wants
  the prompt opts in with `.claude/.test-lock-ask` (still denied with prompts off).
- Tests: `tests/hooks/cases/{card-record-gate,judge-guard-lens,persist-review,test-lock}/` (15
  fixtures), 13 card-gate assertions on a real card, 3 persist and 1 reopen assertion (399 → 431); 3 `--session` card cases
  and 2 usage checks in `tests/requirements-check/`. Adapters: a `card-record-gate.sh` entry in all
  13 (`lint-hook-parity.sh`).
- Review round 1. `--session` holds only the current build's stamps (a card back from QA, rebuilt in a
  new session, passes once that session runs its reviewers); a move finds its card by the call's own
  id or key and the brief's new `card-id:` line, never by a list name; every PR shape is gated (`cd X
  ||` / `;`, a variable or missing `--head` → the branch checked out there, `gh pr new`, the GitHub
  MCP `create_pull_request`) while a literal head no brief names passes; the lens lint applies only
  to a brief that names a run and only to "return exactly this JSON/object" or ready-made findings;
  a refusal for another session's stamps names the card's `session:`; `reviewListId` and the REST
  `/idList` endpoint are documented and gated; a resume in a new session re-runs the reviewers
  (card-run-record.md). Hook suite 431 → 442; one more requirement-check card (QA return, new session).
- Review round 2. The PR gate reads the LAST `cd` before `gh pr`, not only a leading one, and
  resolves `--head $b` / `cd "$WT"` from a `b=…` / `WT=…` (or `export`) earlier in the same command —
  the owner's `export PATH=…; cd <wt> || exit 1; b=…; git push …; gh pr create --head $b` opened card
  PRs ungated (23 real ones measured). A branch that still cannot be read is refused while any
  checked-out card's record does not hold ("name --head literally"). The session hint names
  `claude attach <id>`, which takes a background session's short id or name. Hook suite 442 → 451.
- Review round 3. A `--head` that is only partly literal (`merge/main-into-staging-$S`) is a pattern,
  each unknown part `*`, checked against the card branches it matches — a sound merge-branch PR is no
  longer refused because some other card is unfinished; `${v%%pat}`-style trims of a known variable
  resolve. A `cd` into a directory that is no repository (`cd /tmp && gh -R …`) falls back to the
  session's repository. Hook suite 451 → 457.
- Review round 4. A head pattern checks only the cards whose branch is checked out: a shipped card,
  whose brief stays and whose worktree is gone, no longer blocks `--head "fix/$(cat slug.txt)"`. The
  head is read as one shell word (`"f""eat/x"`, `feat/x\y`). Hook suite 457 → 461.
- Merged with #8 (main c97d9173): the hook-suite count is both PRs' additions over 399 (509). Two
  of #8's review nits folded in: `verify-gate.sh`'s no-python3 dependency check joins package.json
  into one line before matching (a multi-line `"dependencies": {` was never seen), and CONTRIBUTING's
  gate loop runs `gen-baseline-hashes.py --check` on its own line (inside the `for` list it ran as
  three words and printed three false FAILs).

### Edit hooks answer in a git worktree as they do in the main checkout (2026-12-20)

Claude Code runs every hook in the checkout the session was opened in, and card work edits a git
worktree somewhere else. `inject-path-rules.sh`, `module-boundaries.sh` and `inject-blast-radius.sh`
made the edited path relative to `$PWD` only, so in a worktree it stayed absolute and matched
nothing: MEASURED on the reference monorepo, an API file drew 11 path-scoped rules in the main
checkout and 0 in a worktree, beside the repository or inside it. Every rule with `paths:`, every
declared module boundary and the blast radius were off for all card work, silently — a context hook
that says nothing exits 0 like one that works. `verify-gate.sh` gated the main checkout alone, so a
worktree with red tests stopped clean.

- NEW `templates/repo-baseline/.claude/hooks/_edit-root.sh`, sourced (not wired): finds the
  checkout that holds the edited file and the same sub-path there; the hook reads that checkout's
  rules, catalog, graph and linter, falling back to the session's copy only for a file the worktree
  lacks (the gitignored graph). A file in no repository, or in an unrelated repository with no
  `.claude/`, gets nothing. It records each worktree of the repository a session edits.
- `inject-path-rules.sh`, `module-boundaries.sh`, `inject-blast-radius.sh`, `post-edit-check.sh`
  use it. `verify-gate.sh` gates the session's checkout and then every worktree the session edited,
  each with its own gates; a block anywhere blocks, and each report names its checkout.
- `tests/hooks/run.sh` +17 assertions: the same rules and the same boundary refusal in a worktree
  beside the repository and inside it; the worktree's own rule text and catalog over the main
  checkout's (a hook that falls back to the main checkout fails); a sub-directory session; nothing
  for a file outside every repository; verify-gate blocking on the edited worktree only. 8 of them
  fail against the previous hooks.
- Learning hooks, decided rather than left ambiguous: `recall-inject.sh` stays opt-in even when a
  project has `ai/dynamic/` (benefit unmeasured, the same marker turns on prompt recording, and a
  lesson that must not be missed needs a deterministic read where the work is studied) — written
  into its header. `post-commit-learn.sh` / `post-merge-learn.sh` are on by default where setup can
  wire them; their headers now say why a project's own `core.hooksPath` is left for a person to
  wire, and that a commit in a linked worktree queues into that worktree only.
- Review round 1. The session's copy of a file stands in for a worktree only when git does not
  track it in the main checkout: a rule, catalog or gate script the card's branch deleted no longer
  comes back from the main checkout. A file in a git submodule resolves against its superproject
  (it lost every superproject rule). The Stop gate gates a worktree only while a file THIS session
  recorded there is uncommitted source, reads the record once per line, and holds every worktree
  to one wall-clock budget (`CLAUDE_VERIFY_GATE_BUDGET`, default 480s; the run's process group is
  killed at the deadline and the worktree reported NOT verified) — several card worktrees could
  otherwise hold a stop for half an hour. Without `_edit-root.sh` the edit hooks exit 1 naming it
  instead of going quiet. `session_id` is sanitised before it names a file; `auto-test.sh` no
  longer skips every file in an agent's `.claude/worktrees/<id>/`. Edits made through the Bash
  tool stay unseen — stated in `_edit-root.sh`. +13 assertions (429).
- Review round 2. A recorded worktree whose tests could not run (no `node_modules`, a runner exiting
  126/127 or "command not found", a test script that refuses an uncommitted tree, and the same in
  gate-check's G1 when G1 alone blocks) is reported "NOT verified — could not run: <reason>", never
  "tests are FAILING" and never a block — card and agent worktrees are often fresh, and a stop the
  session cannot clear by fixing code must not hold it. The session's checkout now runs inside the
  same budget; a missing temp directory is reported NOT verified; an edit is recorded by
  `post-edit-check.sh` once it happened, so an edit another guard refused is not. +8 assertions (437).
- Review round 3. "Could not run" is decided by what cannot be a test result, never by the
  output's words (a red suite prints "Cannot find module" and "command not found" too): a runner
  exit 126/127, a line starting `refract-cannot-run: <reason>` (what a project's test script that
  refuses a dirty tree should print), or a node test command with no `node_modules` and no Yarn PnP
  files — checked after the run, so a Python or PnP project's suite always runs. The gate-check
  path reads gate-check's `--json` verdict (the stderr summary carries a shadow-count suffix that
  hid G1). Recording moved to a new, uncustomised `record-edit.sh` (PostToolUse): a project's
  customised `post-edit-check.sh` is kept by sync and never gained the line. A missing temp
  directory has its own message. +8 assertions (445).
- Review round 4. The missing-dependency reason applies only when package.json declares
  dependencies or devDependencies: a dependency-free `node --test` project, or one whose test
  script runs pytest, is red when it fails. The header names the accepted limit of the
  `refract-cannot-run:` marker. `tests/hooks/run.sh` runs in one scratch TMPDIR removed on exit —
  `run_dir` left one directory per fixture (about 200 a run) in the shared temp directory —
  and `tests/findings-check/run.sh` removes its temp directory. +2 assertions (447).

### `/setup-project --refresh` brings an old install to the current Refract (2026-12-20)

A refresh of a project installed months earlier kept its September backend `/add-feature` and put the
delivery agents beside a command that never calls them, read a React + NestJS monorepo as `server`,
and would have made an always-loaded rule path-scoped. Measured on that project, each is now fixed
in the scripts, not in prose:

- **Delivery is studied.** `study-existing.sh` adds the always-on tracks (detect-tracks.sh's own
  answer for a repo with no signals) when it reads the packs from the profile, `delivery` first.
- **A restructured procedure is replaced, never kept.** A stack pack's `add-feature.md` that carries
  "Where the procedure that lived here went" is a lane preset: it is compared against, and installed
  as, `add-feature.<pack>.md`. The installed bare file without the orchestrator's `pack:` is
  `REPLACE-SUPERSEDED`: `merge-decide.py` replaces it with the pack file and moves only the
  project's own lines, by who reads them — the preamble, the hand-written lines of the old project
  block and every section the orchestrator has (Premise, Output, Hard rules…) into a
  `## Project-specific — carried …` section of the command, which every run reads at every tier;
  lane-procedure lines into every installed lane skill with that section. Verbatim apart from the
  link depth a skill needs; generator-owned anchor lines are left to apply-anchors.sh, and no
  marker pair is written, so each file keeps one clean block. The lineage proves whose procedure
  it was, or the row is DEFER; the ledger records the replacement with its backups. Lane skills
  follow the selected stack tracks
  (`DECLINED-TRACK-NOT-SELECTED`). Fixtures: `test-merge-decide.sh` § 20.
- **A rule's loading never changes by a merge.** The ADJUST fallback now keeps a rule's own `paths:`
  like every other compose; a rule with no `paths:` is not given the pack's default — the record
  lists it under "Decisions for you"; the copy path hands a rule whose scope differs to the engine.
  Fixtures: § 21.
- **`detect-project-kind.sh`** reads workspace members (`apps/*`, `packages/*`) and no longer returns
  141 under `pipefail` when a repo has many matching files (`find -print -quit`); a monorepo with an
  API and a web app reads `browser server`. Fixtures: `tests/stack-conformance` § kind.
- **Installer homes.** Skill sidecars (`references/*.md`) get their snippet links rewritten for their
  depth; the baseline's `ai/decisions/` scaffold is not created where the project keeps its ADRs
  elsewhere (the folder holding the most records wins); `/redesign`, `/art-direct` and the
  design-system lens read `.claude/_extracted-idioms.md`, where Phase 2 writes it.
- **Global install.** `sync-to-global.sh` prunes a link into this repo whose source is gone;
  `verify-sync.sh` reports it as `DANGLING`. `merge-decide.py` reads history from a linked worktree
  (`.git` is a file there) instead of degrading to packs-only. `/refactor`, `/optimize` and
  `/upgrade-dep` say where `characterize`, `baseline-capture.sh` and `behavior-diff.py` come from.
- **A refresh is a three-way merge** (review round 2): against the pack version each file was
  made from (the ledger's last RESOLVED stamp, else history), only what the pack changed since is
  offered; a line the project changed or removed stays as the project has it even when the pack
  later rewords it; a clash keeps the project's side and is listed for a person. Without history a
  file the project edited is not woven at all. Frontmatter is merged key by key, and
  `merge-decide.py --check-frontmatter` gates every artifact's frontmatter after the refresh.
  apply-anchors keeps a facet line a person wrote (`HAND-KEPT`) and records what it writes in
  `.claude/_anchor-manifest.tsv`. Unwired hooks become `.claude/_proposed-settings-hooks.diff`,
  named in the ledger; settings.json is not written. The proof of a refresh includes Phase 4.1.
- **Nothing of the project's comes back changed or lost** (measured on a second refresh of the same
  project): a skill sidecar the project edited is kept (file by file; an older version we shipped
  is backed up and updated); a file the project deleted in its git history, or one that `extends:`
  a retired pack, is declined instead of re-added; a pack line the project replaced in a section it
  rewrote stays out of the weave (from the version the copy was made from, when history exists);
  rules and lenses get deployed snippet links, so a second run writes nothing; workspace members
  come from the declared globs (depth scan only when none, never test/, fixtures/, docs/,
  examples/).
- **The whole order, measured** (review round 3): the base of every three-way merge is EXACT — the
  pack version a version of the project's file equals in the project's own git history, and only one
  that existed at that commit (a pack that later mined the project's line cannot be its base); no
  exact base → the edited file is listed, not woven. The ledger stamp and the "most shared lines"
  guess are gone. The project block is held out of `git merge-file` (a pack section added beside it
  arrives); a pack section whose topic a section the project wrote already covers is listed, not
  merged beside it; a superseded command keeps its project block whole, hand-written facets
  included. AGENTS.md's discipline block is merged three-way against the template version it was
  copied from (`_merge-marked-block.py`), never overwritten; Phase 4.8 composes before it compares,
  so an unchanged tree is a no-op with no backup. Preflight selects only the packs the profile
  names plus the always-on ones; a detected pack it does not have is `PROPOSED` in the ledger. The
  proposed hook wiring goes per (event, matcher, hook), so test-lock on `Bash` and the
  `Read|Grep|Glob|Agent|Task` group are proposed.
- **Every reviewer /task dispatches can close a card** (review round 4): the study has no size
  ladder — every installed file that differs from its pack file is MERGE, and the engine decides
  it from its exact base; a contract paragraph (the reviewers' `refract/findings/v1` clause, or one
  a pack marks `<!-- refract:required-contract -->`) is inserted whatever the row's verdict, no
  project line touched; a deferred row's ledger line says DEFER instead of a stale stamp; /task's
  install check names a reviewer without the clause. A file with no history or an uncommitted
  edit has no exact base. A line is compared normalised and written as the project has it: the
  base's spelling is taken only when both links reach the same file or the installer wrote the line,
  and the project's spelling is written back wherever the pack left the line alone. The pack `/refactor` overlays cite the card run record; a retired pack gets no
  precedent file; the settings proposal carries the review-stamp denials. A project block whose
  neighbours both changed goes back before the first heading (not at the end, where apply-anchors
  injected a second one), and the loser of a cross-pack name collision is settled in the ledger
  (a second refresh had written the other pack's version over the winner).
- **A second refresh writes nothing** (review round 5): ledger lines are replaced where they stand
  (only a new key is appended), and the settings proposal's row is updated in place and only when
  it changed, so the two writers no longer reorder each other's lines and no backup is taken for
  an unchanged ledger. The findings clause goes under the project's own Output heading (`Output
  format`, `Return`); a probe the installer moved onto the project's root keeps that root when the
  pack rewords it.
- **A ledger row belongs to the key at its start** (review round 6): a cross-pack collision row
  names the winning file, and a substring match read it as the winner's row, losing the winner's
  hand-written reason and choosing between rows by Python's hash seed. The merge engine and the
  study now read a row's key from its own `- `<key>` →` prefix.

### `/task` runs the routed command or the card stops; design and review are never skipped (2026-12-20)

MEASURED on a project that used `/task` daily for a month, from its session transcripts: 0 of 22
card runs reached the command `/task` routes to (`/add-feature`, `/fix-bug`, `/do`), 0 of 238
card-building agents did, no architect or plan critic ever read a design, a second reader ran on 2
cards in 21, and every card still closed — the closure check read only the requirement list, which
a hand build ticks as easily as a routed one. `/task`'s `allowed-tools` did not even carry `Skill`.

- **The dispatch is a hard step.** `/task` (and `/do`) carry `Skill` and `Task` (the agent tool); Phase 4
  invokes the routed command with the Skill tool and refuses to build the card in the session or
  through an agent briefed by hand. Cards run side by side only as `--sessions` (a subagent cannot
  start the reviewers a card needs), and one card is one run: never sliced across agents, never
  split across two routed commands.
- **The route is settled first, then the install is checked.** A card no label routes is routed by
  `/do --route-only` and dispatched to that command directly; under `card=` the target must be one
  of the five commands that keep a record, else the card stops. A stale install stops the card
  before it is moved: no delivery pack or `plan-critic`, a routed command that does not cite the
  run record, no `code-reviewer` / `test-reviewer`, or a `requirements-check.py` whose `--version`
  is older than `record 3` (an older copy dropped every flag and passed). A touched area's reviewer
  that is not installed is named before the build.
- **A run record every routed command writes** into the card's record folder
  (`templates/snippets/card-run-record.md`): `run.json` (command and one of its own tiers, the
  reason, the dispatch it belongs to, the areas the diff touches, each stage with its time, each
  reviewer with its `review-<agent>.json`), `design.md`, and `review.md` (every finding `fixed
  <sha>`, `decided — <reason>` or `asked — <where>`). Before each build `/task` moves the previous
  build's record to `runs/<n>/` and writes `dispatched: <time> <head sha>` to `brief.md`, so a card
  back from QA never closes on its first build's record. `/task` itself writes only that line, the
  archive and the second reader's part. Wired into the delivery `/add-feature` (T0 too, under
  `/task`), both `/fix-bug`s and the backend fallback, `/enhance-ui`, `/refactor` and `/optimize`;
  `/review-changes` reports in its format.
- **The closure check refuses.** `requirements-check.py <record folder>` exits 1 with no `run.json`,
  a command/tier pair that is not the command's own, an earlier dispatch's record, a stage missing
  or out of order, a required reviewer absent, `UNREVIEWED` or without a non-empty
  `review-<agent>.json` naming it, an unfinished second reader or one of its findings unrecorded, a
  `review.md` item that is neither a finding nor `- none`, or a finding with no outcome.
  Each `review-<agent>.json` is JSON naming its agent, with a verdict and its findings by id, and
  every id must be a line of that agent's section: a reported finding cannot be dropped. No F-id
  repeats in a section or hides in a quote, heading, paragraph, bold or code fence; the second
  reader writes a line per check and a true count. `--diff=<base> --worktree=<card worktree>`
  (`git -C`) requires the card's branch and a non-empty diff, derives the areas from the changed
  paths (and a project's `areaPaths` globs) and fails an area `touches` leaves out, holds a
  trivial tier to one file and away from schema/security/tenant paths, requires every `fixed
  <sha>` to be a commit of the card, and refuses code committed after the last `review` stage (a
  fix appends a later one; `/task` commits only the task file). An unknown flag is refused
  (exit 2); `--json` prints one object; `--version` names the record format. Pinned by `tests/requirements-check/run.sh` (the gap cases, `--diff`, the tier table,
  the trivial tier, and that every routed command and the snippets carry the record) and by
  validator fixtures (`tests/validators/requirements-check.py/`: two whole records, 23 broken ones,
  each one defect a review found).
- **The record rests on what the builder cannot write** (review round 3: a reviewer wrote 19 records
  by hand that passed). Each reviewer is briefed with the card's `run_id`; its own
  `refract/findings/v1` output, stamped by `persist-review.sh` (signer, agent id, the scope it
  judged), is the verdict, read where the hook writes it and required fresh against the tree, not
  authored by its signer, copied unchanged into the record. `run.json` carries `run_id` and each
  stage's `head`; git, not dates, decides: no product commit before the `design-review` head or after
  the last `review` head (merges against their first parent), no stage later than now, the dispatch
  head a real ancestor (the fork point on a first build), the `--diff` base the card's merge-base,
  `--diff` required on a record folder. The second reader is stamped too (lens `second-reader`), one
  check per line, no F-id in prose. Areas gain `money` (`domain-model-auditor`), `tenant` by default
  from repository/query/entity paths (`"multiTenant": true` needs `areaPaths.tenant`), style sheets
  as `ui`; T0 is documentation only; `src/spec/` is product code; a `fixed <sha>` must change product
  code. The baseline settings deny tool writes to stamped reviews and their copies.
  `tests/requirements-check/cards.py` builds every case as a real card in git — the honest card
  passes, each probe is refused — and the validator fixtures name those cases.
- **Round 4: honest work closes, and the stamp rests on Claude Code's own files.** A stamp counts only
  when `signer.transcript` is Claude Code's subagent transcript for that `agent_id`, its meta names the
  agent and `finished`, the parent session dispatched it with that tool-use id, its last
  `refract/findings/v1` object is the stamp's findings, and the session never ran the stamping engine
  by hand; `persist-review` refuses a transcript path that is not a subagent's. The check imports no
  code from the card's worktree (and refuses its own copy there unless it is the base's), reads
  `task-flow.json` as the card's base holds it, takes the base from the remote's branchFrom (named in
  the PASS line) and refuses a branchFrom ref moved onto the card. The first dispatch must be on
  branchFrom; an earlier build is proved by its archived record and its plan-critic stamp, not by a
  `runs/` folder. Findings are `F<round>.<n>`, so a re-review's F-1 is never an earlier one. A stamp is
  good when the files it judged are unchanged or a later stamp judged them — a fix is reviewed by the
  lens that found it. No copies of stamps (the guard refused the documented `cp`). /fix-bug Phase 5 and
  add-feature P12 rule updates run before the last review; a failing test may come before the design
  read; money and every area skip documentation and the task file; the card's commits are its
  first-parent line since the first dispatch, so merging branchFrom is fine. `cards.py` stamps through
  the real persist-review from a fake Claude Code layout, builds its 74 cases once (cached) and shares
  them with the validator harness.
- **Round 5: the real hook path, and the last hardening round.** `persist-review` finds the run's
  worktree by `run_id` (`git worktree list`), so the SubagentStop hook — which runs where the session
  was launched, the main checkout under /task — stamps the card's worktree; `cards.py` now runs the
  hook from a separate main checkout. A stale area review is carried by nothing: after a fix,
  `code-reviewer` and the reviewer of every area the fix's files are in run again (test-reviewer and
  the second reader are carried by the later code review). The base must be on the real remote
  (`git ls-remote`; unreachable → refused). A reviewer started by an agent is read from its parent
  agent's transcript; one launched with no subagent_type is refused with the fix named. The
  engine-by-hand scan matches execution, not a grep of the hook's name. A config root under a temp
  dir or the worktree is refused unless `--test-config-root` (printed in the PASS line). The card
  cache keys on every input and the CI run. Deliberate fabrication beyond this is named in HONEST
  LIMITS and left to the gate hook (owner approval). Record format 6.
- **Review round 6 — what a session can skip without fabricating anything.** An area in `touches`
  that no card path reaches (money declared, the COD rule in `order.financial-policy.ts`) re-runs
  its reviewer after any code change that follows its review. `areaPaths.<area>` replaces that
  area's default for every area (`[]` switches it off), and the `security` default is access
  control and secrets only — auth / permission / session / crypto / secret folders and names that
  say so as a word; a business `*.policy.ts` or a `guard` in an ordinary name no longer requires
  `security-auditor`. The engine-by-hand scan reads only the commands a shell line runs at a
  command position — heredoc bodies, quoted strings, `echo` and commit messages run nothing, and
  `refract_records.py scope` (read-only) is fine; on the owner's long session it found 0 of 73
  commands that mention the hook, where the old regex refused 14. `branchFrom` absent → the
  remote's default branch (`git ls-remote --symref`); a bare `main` → `<remote>/main`. A reviewer
  briefed with the run that ends without its findings object is recorded by `persist-review.sh`
  (`reviews/<agent>.no-findings.json`, a message to the session) and the check says "dispatch it
  again"; the ten reviewers the check can require say so in their own `## Output`. `/task` Phase 6
  fetches before the check. Record format 7.
- **Review round 7.** Every framework access guard (`*.guard.*`) and every `api-key` file reaches
  `security` again, wherever it sits (`merchant-grant.guard.ts`, `order-api-key.guard.ts`), while
  `order.guards.ts` and `merchant-catalog-guard.ts` stay out. `areaPaths` globs match whatever the
  case (`*financ*` reaches `FinancialBreakdown.tsx`).
- **`onlyMembers` by script**: `task-briefs.py members --me=<id>` prints `take`/`skip` per card.
- **One review rule** (§ 5 of the snippet), cited by `/task`, `/add-feature`, `/fix-bug`,
  `/enhance-ui`, `/refactor`, `/optimize` and `/review-changes`: under `/task`, `code-reviewer`,
  `test-reviewer` and the reviewer of every area the diff touches (api, ui, i18n, a11y, tenant,
  schema, security) at every tier, trivial included. Removed the contradictions: `/fix-bug`'s Heavy
  row owning "reviewer dispatch" while § Review said "Always", and `/review-changes`' "skip trivial
  diffs" applied to cards.
- **The design read** (§ 6): under `/task`, `plan-critic` reads the technical design before code at
  every tier but trivial (T3 included); trivial is the only thing a tier may skip.
- **A fixed second-reader prompt** (`templates/snippets/second-reader-build.md`) the dispatcher fills
  with paths only: behaviour against the requirement list AND the build — every reader of a fact,
  one source per fact, the server holding what the screen refuses, reuse over rewrite, an edit log
  for money fields, comments the diff made false. It writes into the card folder, never under the
  home folder (where the sandbox refused the one reader that ran, and its eighth finding was lost).
  The builder ticks; the second reader checks; its findings are fixed by resuming the routed
  command, never by `/task`.
- **`onlyMembers`** in `task-flow.json`: `next`, `--drain` and `refine` take only cards whose
  members are exactly the provider token's account, compared by id per provider (`task-providers.md`
  names each **me** call); every other card is listed as skipped.

### Agents say when not to use them, judges hold no Write/Edit, and two baseline rows widen (2026-12-20)

An installed project measured over a month showed the agent layer failing in four ways, each fixed
here with a check rather than a sentence:

- **Tool-less agents came from the fallbacks.** `_examples/<agent>.md` is copied verbatim when
  extraction has no signal, and 49 of 71 agent fallbacks had no `tools:` line, so the installed
  reviewer held every tool, Write and Edit included; 23 carried a retired description.
  `lint-tool-scoping.sh` reads `agents/`, never `_examples/`. Every fallback now carries its
  source's `tools:` and `description:`, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails
  one that differs (fixture `fallback-agent-tools-loss`).
- **Descriptions said what, not when not.** 74 of 100 agent descriptions named no neighbouring
  owner, so two agents claimed one ask. Each now says when to use the agent and when not, naming the
  `@agent` or `/command` that owns the next ask; `lint-description-budget.sh` § AGENT ROUTING fails
  a description with no when-not clause, and an unquoted one YAML would cut (`@tenant-isolation-reviewer`
  shipped "…the #1 SaaS…", listed everywhere as "…Catches cross-tenant leaks, the"). The agent-listing
  ratchets in `_install-set-baseline.txt` were raised for it, with the reason on each line.
- **Judges that can edit.** `@align-gate-auditor` held `Write` for one history line; it now returns
  the line and `/align-gate` appends it verbatim. In `lint-tool-scoping.sh` no judge (`reviewer`,
  `auditor`, `critic`, `verifier`, `arbiter`, `integrity`) is exempt from the no-Write/Edit rule, and the
  lint fails when it read 0 agents.
- **A UI diff at T1 had no usability reviewer**, and `/enhance-ui` dispatched none. `lane-frontend`
  and `tiers.json` (T1 `lite.P10`) now run `@ux-reviewer` at every tier on a rendered surface;
  `/enhance-ui` Phase 6 dispatches it.

`@tenant-isolation-reviewer` also grades against a project's **declared** isolation split: where the
project names the paths its database-level layer guards, the paths that rely on the app filter alone
by design, and the gate holding each side, a declared app-filter-only path is reported once, not as a
HIGH per ORM read; a declared-guarded path running outside the layer is HIGH. The declaration
changes only the below-app grade: a declared path the app filter does not reach (raw SQL, an
unfiltered QueryBuilder, upsert, `em.insert`) is still an escape hatch, and a declared path whose gate
is absent, not run or misses the change is graded as app filter only.

Engineering baseline: **WEB-6** now fires on any refusal the screen makes before a write (a form
rule, a state guard, a limit, a disabled or hidden action) and is MET only by the server's refusal
and an API test that sends the refused write; **WEB-7** covers every action hidden or disabled for a
role, permission or plan; new **ARCH-12**, one source per business fact: a status, marker, balance or
flag is written where it happens and read from there, never computed in one reader. Both found as
High defects that passed unseen in a measured review: a guard enforced only in the browser, and a
marker synthesised in one SQL reader that the guard and the other readers never saw.


### `/task` writes a plan before it builds, ticks it while it builds, and keeps it in the project (2026-12-19)

The brief and the study lived in a gitignored folder and on a side branch, so the person never saw
them in the project, and a session that stopped (closed, a power cut) left no trace of where it was.
Now each card keeps ONE file in the project (`taskFile`, default `ai/tasks/<key>.md`), tracked on
its branch and merged with its code:

- **Plan, before any code**, once the questions are answered: what is asked, what it is a kind of,
  the questions with their answers and dates, what changes where (each place found by a search),
  what does not, the risks, the steps with the check that proves each. `/task plan <ref>` stops
  there for the person to read it. The plan stage writes only that file: `task-file.py
  plan-commit` refuses any other change.
- **Ticked as it goes**: `task-file.py tick` is refused until the step's work is committed, then
  commits the tick with its time, commit and proof. `/task <card>` in any session runs
  `task-file.py where`, says in one line where it stopped, and goes on from there.
- **What happened** and **what we learned** close it: a question whose answer was already written,
  a step redone, a fault found after done. `task-file.py index` generates a line per task and a
  lessons page by kind, which `/task refine` reads before it writes a question.
- **Replaces** the committed `brief.md`, `design.md`, `acceptance.md` and the typed
  `ai/features/_index.md` line of a `/task` card, the `record` key, and a `--sessions` card's
  `result.md`. No person's name, email, phone number or key-shaped string passes the check.
- `scripts/task-file.py` (+ project copy, `tests/task-file/run.sh` in CI). `task.md` is shorter
  than before.

### `/task --sessions`: every card in a full session of its own (2026-12-19)

Twenty cards in one session mix and are summarised on the way; twenty sessions opened by hand are
twenty prompts. With `--sessions` the calling session studies the batch, asks every question once,
opens one background session per card (`claude --bg`), tells the person which one waits for them,
checks each result against the brief with a fresh reader, and reports once. Cards that touch the same
place run one after the other. A running session does not take a relayed answer as the person's, so the
answers are in the brief before it opens.

### A fault is told only with its proof; a choice is asked about (2026-12-19)

A scan of one project was reported as hundreds of faults before anyone had checked which were faults
and which were chosen. The refute protocol asked whether a claim was real, never
whether the behaviour was meant, nor for which kind of customer.

- **`refute-before-report.md` § 0:** a fault is a requirement quoted and broken, a rule held at one
  door and not at its sibling, or a technical failure shown by a run. Before it is told: the search for
  a sign it was chosen, the kinds it covers, a second reader. No proof → a question. Security too.
- **`scripts/findings-check.py`** (+ project copy, 35 checks in CI): the only counts told are the ones
  it prints, and a quote that is not in the file it names fails.
- **Texts that said the contrary now point there:** the similar-bugs scan, `precedents/business.md`,
  `/audit` (every tier, and `--assess`), the verifier, and the always-on claims rule.
- **backend pack 2.5.2.**

### A question is asked only when the files cannot answer it; a rule is checked on every action (2026-12-19)

On one project a study wrote six questions, and the second reader found all six answered word for word
in what the product owner had sent. The rule against it was prose: nothing asked the writer to show a
search, nor the second reader to show where it looked. On the same project two cards whose rules held
for a new record shipped, and the rules were lost when the record was edited or copied; one of them
refused live records nobody had counted.

- **`study-before-build.md` § 6, questions in two stages.**
  - The writer reads every source whole, notes candidates, and writes a question only with the words
    searched, the nearest sentence and why it is not enough.
  - A fresh reader gets the sources and the bare questions, with one fixed prompt
    (`question-second-reader.md`), and tries to prove each needless: `answered`, `smaller` or `open`.
  - `questions.md` keeps both readings. `scripts/questions-check.py` (+ project copy, 36 checks in
    CI) lets out only the questions that survive, and prints the rest as "Answered from the files".
- **§ 2b, every action on the record**, not its birth alone: an `Actions` table, one column per kind
  of record. `requirements-check.py` holds its cells, and refuses a list started from 2026-12-19 on
  that has none; older lists close as before.
- **§ 4, what already exists is counted** on live data, with what happens to each group.
- **§ 5, the gaps in the card itself** go to its owner before the build, each with a proposal.
- **`/task` 1.13.0:** runs the check before it posts a question, in refine, a single card and a drain;
  the person's page shows each question's nearest sentence, the gaps, and the questions dropped.
- **business pack 2.3.0:** `/analyze-task` and `/expand-task` do the same.

### `/task --from=<list>`: take only from the lists you name (2026-12-10)

A drain took from every pick list, so working only the cards QA sent back (a `Fixing` list) meant
editing `.claude/task-flow.json`, a tracked file, and putting it back afterwards.

- **`/task` 1.12.0:** `--from=Fixing` (or «من Fixing بس») narrows `next`, `--drain` and `refine`
  to the named lists for that one call, in the order named.
  - A name that matches no list on the board halts and prints the lists that exist.
  - A list outside `pickFrom` is taken because the person named it, and the run says so.
  - A fix-list card is still a fix, and only approved briefs are built.

### What setup installs stays true: anchors re-checked, paths resolve, a finished port retires its pack (2026-12-10)

On one project, 74 of 150 agent and skill anchor blocks still described the old database weeks after
the profile was corrected, and nothing failed. The blocks also cited log files, mocks and deleted
files as "where this applies", and a markdown heading as a base class. 127 paths in installed files
pointed at pack-source locations that never exist in a project.

- **`apply-anchors.sh`:**
  - `--check` writes nothing and exits 1 on a stale block: a facet line older than the profile, a
    cited extract file the project does not keep, or a relevance line pointing at a deleted file.
  - `--only <kind>` refreshes one kind of artifact alone.
  - Each search term runs once per run, against one list of source files (no logs, docs, mocks,
    tests or generated output). Before, it ran two full-tree greps per term per artifact.
  - Base classes come from real declarations, as `Name` (`path`).
  - 44 checks in `test-anchor-citations.sh`.
- **`/setup-project-health` and `/check-health`** report stale anchors as a failing line.
- **Installed paths:** `lint-pack-source-paths.py --fix` rewrote 297 pack-source paths in 116 pack
  files to their installed form, and the lint now runs in CI.
- **`/setup-project` Phase 4.6:** `check-installed-refs.py` lists every `/command` and
  `.claude/rules/x.md` an installed file names that the project does not have. Each one is rewritten
  to its stated fallback or logged as `UNRESOLVED-REF`.
- **A finished port** (`v1_status: reference`, or the ledger gone) leaves the migration pack out of
  a refresh and prints `migration pack: retired`; `--include=migration` overrides.
- Already right, so unchanged: a pack command sharing a global's name (`/refactor`) is labelled a
  pack overlay in each copy.

### Commands keep what the project decided: no dead routes, no needless asks, no whole-suite runs, no stash (2026-12-10)

A review of one project's installed commands, set against two cards that shipped narrow, found
defects that every `/setup-project --refresh` would bring back.

- **No needless asks.**
  - `/add-feature`'s lanes extend a near-duplicate instead of halting to ask; replacing it needs a
    one-line rationale.
  - A shape question outside the escalation triggers is decided and recorded.
  - `/fix-bug` fixes a technical ripple at the root and asks only when a caller relies on the old
    behaviour as a business rule.
  - `/simplify` applies every candidate that passes its gate.
  - The person is still asked for an unstated business rule, a new technology, an outside owner or
    real harm, and an improvement's options still come as a decision card.
- **No whole-suite defaults.** `/add-feature`, `/fix-bug`, `/pre-commit`, `/review-changes` and
  `/run-tests` run the tests the change reaches, at the run's test level. The full suite runs only
  on the person's word; typing `/check-health` is that word.
- **No `git stash`.** Every command that said "commit or stash first" now says to commit, or to run
  in a fresh worktree. One stash serves every worktree, and parallel agents lost each other's work.
- **No dead routes.**
  - Domain checks (`/prompt-eval`, `/simulate-webhook`, `/tenant-leak-audit`) run only when their
    domain is installed.
  - Rules files no pack ships (`auth.md`, `secrets.md`, `align-discipline.md` without the align
    pack) are cited conditionally, with a fallback.
  - Pattern files are read when present, and an absent one is named.
  - `ai-patterns/` paths read `ai/patterns/`.
- **The migration pack after the port.** "V1 wins" holds only while the port runs. Once it is
  finished, the spec and today's v2 decide.
- **Nothing an audit did not fix stays in its report alone.** `/audit`, `/optimize`,
  `/security-audit` and the review snippets prepare `/task add` cards for the leftovers and ask
  once. They never file on their own, since a card on a shared board is the person's call.
- Packs: align 2.1.1, backend 2.5.1, code-quality 2.3.1, delivery 1.6.4, devops 2.1.1,
  learning 2.1.2, migration 2.0.4, security 2.6.1, testing 2.5.2, ui-ux 1.36.1.

### Reviewers, testers and analysts check the spec, not only the diff (2026-12-10)

The requirement list from the previous entry only helps if what reads a change reads it too. Every
reviewer read only the diff. A review of the diff sees what is there and cannot see what is missing,
so a card that shipped without its image door's currency step passed every review, and the skip sat
in the PR body.

- **Reviewers:**
  - `@code-reviewer` gains two questions: did the change reach every place the thing lives (§ 2b),
    and what does the spec ask that it does not do (one row per requirement line, plus a grep of the
    PR body and notes for admitted skips).
  - `@api-reviewer`, `@ui-reviewer`, `@ux-reviewer`, `@test-reviewer` and `@business-auditor` give
    one row per requirement line. A behaviour checked without a real flow is said to be unverified.
  - `/review-changes` blocks on an open line, a spec line with no list line, or a skip left in a PR
    body.
- **Testers:**
  - `@test-engineer` and `@endpoint-tester` test what the spec says. A line the code does not do is
    `MISSING`, never pinned as today's behaviour.
  - `verify-with-playwright` walks every line that reaches a screen, as each role.
  - Endpoint tests read a write back, and assert the status the project's exception filter sends,
    not a fixed `422`.
- **Analysts and architects:**
  - `@business-analyst` writes the numbered list, which every acceptance criterion cites. A spec
    line is never dropped into "out of scope" on the agent's own judgement.
  - `@api-architect` and `@ui-architect` map every line to what serves it.
  - `/analyze-task` and `/expand-task` read the task as its product owner would and write the list.
- **Build commands close on it:**
  - `/redesign`, `/art-direct`, `/add-theme-variant`, `/ui-sweep`, `/ui-crawl-fix`, `/ui-audit` and
    `/tdd` now close with the standards gate.
  - `/execute-plan` and the agent fan-out give each sub-agent the lines it owns, and get each back
    `built` or as a question.
  - `/tdd`'s `Follow-ups:` became `Questions for the person`.
- **Fix now:**
  - `@bug-investigator` fixes siblings in the same change and measures those whose cause lives in
    data.
  - `@convention-drift-detector` fixes a technical drift row in the same pass.
  - `@dead-code-finder` flags every TODO, dated or not.
  - `design-iterate` shows variants and stops, and matches a handed design element for element.
- Packs: backend 2.5.0, business 2.2.0, code-quality 2.3.0, delivery 1.6.3, frontend 2.3.0,
  learning 2.1.1, testing 2.5.1, ui-ux 1.36.0.

### A card is understood as its product owner means it, and closed against its spec line by line (2026-12-10)

Two cards on a real board shipped narrow.

The first was built to its words. A "manual carrier" got no pricing, printed «يدوي» on the waybill
instead of its name, and got a filter of its own. A manual carrier is simply a carrier without an
API, so everything a carrier does applied from the start. The study's own rule caused it: "never
add a place the task did not ask for" turned a business definition into a word list.

The second had a sound study and an approved brief, and still lost lines at the close. The card
was split into slices and built outside `/task`'s Phase 6. One slice's PR said in English "not
done: the currency step"; nobody told the person; and the tester's steps were written from the
build, so the gap was invisible. Over six weeks, 36 cards came back from QA 61 times, most for a
door, a role or a case the card took for granted.

- **study-before-build § 2b (new): read the task as its product owner would.**
  - One sentence names what the thing is: "X is a kind of Y, differing only in Z".
  - A kind of Y inherits every place Y appears: pricing, prints, filters, reports, money,
    permissions, notifications, the API, every portal. The places are found by searching the code
    and listed `inherits` / `differs because Z` / `question`. Inheriting is the definition, not
    added scope.
  - The day of every person who meets the change is walked end to end before any code.
  - What the definition, today's rules or a precedent settle is decided, not asked.
- **§ 3:** the places § 2b marks `inherits` are in scope. Only a place neither the task nor the
  definition settles is a question.
- **§ 6:**
  - a screen change carries its look in use, checked by a second design reader;
  - every brief gets a second reader, who asks "what would the product owner expect that this
    brief does not cover?";
  - **the requirement list.** A card with a spec, or one that reaches more than one door or role,
    gets `requirements.md`. Its sections are what it is, the places, the doors and roles, the walk,
    the cases a tester tries (save → reopen, edit again, the unit switched back, a second sheet),
    the design elements, and the spec broken into numbered lines, one rule × one door each. A small
    card's `Steps` are its list. A project's own `.claude/templates/card/requirements.md` sets the
    shape when it ships one.
- **`/task` 1.11.0, Phase 6: the list closes the card, however it was built.**
  - Every line is ticked `built` (`file:line` + test), `question` or `skipped` (approved by name),
    by a reader who did not build it. A slice's PR is never the record.
  - A "not done" an agent writes is said to the person in that turn.
  - Every test expectation the diff changed maps to a requirement line or a brief decision. A
    dropped behaviour is never listed as "unchanged".
  - The project's `card-closure-check` runs when it ships one; otherwise `requirements-check.py`
    does. A failing check moves the card nowhere.
  - A "Closing a card" checklist sits at the top of the command, so the step that decides the card
    is not the last thing read.
- **How-to-test comment:** written from the list. A line still `question` or `not built` opens it
  in a «مش في الجولة دي» / "Not in this round" block, so a partial build is never tested as whole.
- **Drain:**
  - cards whose diffs share a file are read in pairs before they merge onto an integration branch;
  - a parallel agent gets the requirement lines it owns and returns each `built` or as a question;
  - an agent writes its outputs in its card's own folder.
- **The standards gate (Step 2) closes the requirement list for direct runs too**
  (`/add-feature`, `/fix-bug`), so there is one place a run is closed, not a second gate beside it.
- **fix-bug-core § 2:**
  - the similar-bugs search also checks every place of the thing;
  - a sibling whose cause lives in data (a carrier's zones, a tenant's settings) is measured, never
    judged by reading.
- **`scripts/requirements-check.py` (new, + project copy):** reads the list's Requirements section
  (`R<n> · § · rule × door · status`, or a table with a Status column). It exits 1 when:
  - a line is still empty or `not built`;
  - a `built` line lacks a `path:line` and the test that holds it, or says "partly";
  - a `question` has no answer;
  - a `skipped` line names no approver;
  - a code fence is never closed;
  - `--required` is given and the card has no list (its brief's header says `requirements: list`).

  It prints the "Not in this round" lines: the skipped ones and the questions an answer deferred.
  Pinned by `tests/requirements-check/run.sh` (29 checks, in CI).
- **`/merge-to` 1.3.0 and `/task`'s git flow: merge, never cherry-pick.** An integration target
  takes `branchFrom` first (`merge/<branchFrom>-into-<target>`), and a conflict branch, cut from
  that sync branch while it is unmerged, merges the card in. A squash-only target cannot hold
  `branchFrom`; the person is told once and the step is skipped. A cherry-picked copy leaves the card's commits outside the target, so the gap grew with
  every card. A combination defect is fixed on the branch that lands second, so the release PR
  carries it.
- **Test levels:**
  - a batch can be tested once after it merges (`--test=once`, «مرة واحدة»);
  - testing.json's `default` sets the level a request that says nothing gets: `stage2`, `ready`
    or `no-test`, never `full`. `test-level.py` now honours it in `words` and `get`, and reads
    `--test=once` as `"once": true` instead of refusing it (7 new checks).
- **`"record": false`** in task-flow.json: for a repository kept in one language the briefs are not
  written in, the brief's folder and the `task-briefs` branch are the record.

### Every task is reviewed for security and performance, whatever its size (2026-11-30)

A performance review of a real project found the same defects across the system:
- a row read two to ten times in one request;
- whole entities loaded to serialise three columns;
- a save per row inside one transaction;
- a usually-empty poll that cost hours of database time a week.

The owner then wrote rules so every task would get them right from the start, in
`ai/_convention-cheatsheet.md`. Nothing checked them after a task:
- `@code-reviewer` read `ai/conventions.md` but not the cheatsheet;
- `@performance-optimizer` never ran on a small task, and on a medium one only when someone called
  the path hot.

Security had the same shape. `/add-feature`'s backend lane ran a diff-scoped security audit, but
only on an endpoint, a write or an external call, never on a read, which is where a tenant leaks.
`/fix-bug` called the security reviewers only for auth or crypto. A frontend change had no row for
HTML or links built from data.

- **The standards gate, Step 1b (new): two reviews the change triggers, at every tier.** Every
  build command already runs the gate.
  - **Security:** `/security-audit --working-tree`, on an endpoint, a query or read path, a write,
    an external call, an upload, a consumer, HTML or a link built from data, or a credential.
  - **Performance:** `@performance-optimizer` as a lens, on a query, a route, an index, a screen's
    requests or a poll.

  Both read the working tree: the gate runs before the commit, so a review of `main...HEAD` would
  have seen nothing. One security review runs per change, at every tier. `@security-auditor` and
  the specialists are dispatched from inside it, never a second time beside it. A trigger also
  fires whenever a row the review closes fired: a permission map, CORS or a cookie setting, a log
  line with user data, a heavy dependency.

  Their rows close `MET` only on the review's verdict, never on the builder's word. A review
  that cannot run leaves the run INCOMPLETE and names the install that closes it, and so does a
  triggered security review that reports an empty scope. The gate also carries the project's own
  rules (`ai/conventions.md`, `.claude/rules/`) into the plan and the ledger like rows. `data.md`
  now loads for a route that reaches the database, not only for a query file.
- **`tiers.json`:** T1 runs P8 (security) and P9 (performance) whenever the diff triggers Step 1b.
  T1 used to run neither, so a small task that added a query was never reviewed for either.
- **WEB-15 (new):** HTML rendered from data goes through the sanitizer, a link or redirect built
  from data passes an allow-list, and a credential never goes in a URL.
- **Rows that fired only on "adds" now fire on "adds or changes"**, since a bug fix that rewrites a
  query is where a check gets lost.
  - DATA-5, DATA-11 and DATA-12 fire on a changed query too.
  - SEC-04 is per object and per field as well as per action. It fires when the query that loads
    a record a user acts on changes: a fix that drops `ownerId` from `findOne({id, ownerId})` now
    needs a test that another user's id gets 403 or 404. It also fires when an action gains a field
    not every caller may set, such as a discount a customer must not set on their own order.
  - WEB-13 fires when a section that loads data moves into a tab panel, a dialog or another
    screen, from any command.
  - RES-1 fires when an existing endpoint becomes expensive.
- **security 2.6.0: `/security-audit --working-tree`.** It reviews the uncommitted change and the
  branch's commits, never falls back to a whole-repo scan, never stops to confirm, and maps
  `GO` / `GO-UNVERIFIED` / `NO-GO` onto `MET` / `SKIPPED` / `UNMET`.
  - It finds the base the way the gate scripts do (`REFRACT_BASE`, `origin/HEAD`, `main`,
    `master`), so a `master` or `develop` project is not reviewed as empty.
  - With `--run`, each reviewer's findings are saved in the run, where the final gate's refute
    pass and G7 read them.
  - Its report goes into the run or `ops-local/`, never into `ai/audits/` or `ai/status.md`, where
    it would ride into the feature's commit.
- **`detect-tracks.sh`** installs the performance pack for any project with a database. It was
  installed only for a frontend, perf tooling or a cache, so a plain API with Postgres, a Spring
  service or a Go service had no one to run the performance review.

- **Engineering baseline, nine new performance rows**, each with what fires it, what counts as
  proof, and how it degrades where a dev machine cannot produce the proof. Every build command
  closes them through the standards gate. The rules were reviewed before they went in: three were
  corrected and two gaps were added.
  - **DATA-14:** read a row once per request. A re-read is right only inside the transaction that
    changes the row, under a lock or to retry after a version check failed; without that
    exception a stock or balance update races.
  - **DATA-15:** read only what you return, through the path that applies the tenant filter.
  - **DATA-16:** a route's statement count is pinned by a test at two data sizes. Writing the
    count in the PR was the original wording; a test is what stops the next change adding a
    per-row query.
  - **DATA-17:** independent reads run concurrently, capped below the pool. It does not apply to
    a runtime that gives a request one connection or session.
  - **DATA-18:** a usually-empty poll is cheap when it finds nothing. The proof is the plan on
    production-sized or seeded data, else `SKIPPED` naming the command to run on staging.
  - **DATA-19:** an index on a populated table is built without blocking its writes, including the
    migration runner's opt-out from its wrapping transaction.
  - **WEB-13:** a screen's requests are counted, with none for hidden content and no needless
    chain.
  - **WEB-14:** a repeating request pauses while hidden and backs off; a type-ahead debounces and
    cancels. This gap was not in the project's rules.
  - **QG-16:** a change made for speed ships only when it measures better on both sides, with its
    answers proven identical. Folding requests into one is such a change, not a rule of its own:
    the project had measured one fold and kept it out.
- **performance 2.5.0:** `performance-principles.md` carries the same rules, and
  `@performance-optimizer` gains a lens mode for a build command's diff. It checks the fired rows
  and the project's own performance rules (`ai/_convention-cheatsheet.md`, `ai/conventions.md`,
  `.claude/rules/`).
- **delivery 1.6.2, backend 2.4.2, ui-ux 1.35.1:** `/add-feature`, `/fix-bug` and `/enhance-ui`
  run both reviews at every tier on any diff that triggers them.
  - The backend lane's security floor now also fires on a query or read path.
  - `/fix-bug` loads the baseline for its project kind (the web half included), and its Trivial
    tier no longer skips the reviews.
  - `/enhance-ui` now runs the standards gate at all; it never did.
- **code-quality 2.2.1:** `@code-reviewer` reads `ai/_convention-cheatsheet.md`, and so does every
  command's Phase 3 (`phase-3-always-reads.md`).
- **learning 2.1.0: a rule written into the cheatsheet is never regenerated away.** The cheatsheet
  is derived from `ai/conventions.md` and capped at one screen, so the next regeneration would
  have deleted the project's hand-written rules. KN-13's fix, "regenerate", would have done the
  same. `@knowledge-curator` now folds lines a derived file carries and its source lacks into
  the source first, then regenerates. The cheatsheet stub says new rules go in
  `ai/conventions.md`.

### The card carries questions, answers and test steps only (2026-11-28)

`/task refine` posted each card's full plan on the card, ending with a `— /task` signature. The
team reads the card: the plan confused them, and a tester who reads a plan tests the plan instead
of the product. The owner asked for the questions alone at the start, and the test steps alone at
the finish.

- **`/task` 1.10.0, § Board comments** (new): three kinds of comment, nothing else.
  - **Questions:** when a brief has any, and when a question or a decision card appears mid-build.
  - **Answer:** one short line per question answered in the chat.
  - **How to test:** the steps only. No "what changed" line, AC list, checks, verdict, SHA or PR
    link.

  The plan, approval, gate approvals, park and halt notes, and works-as-designed decisions go to
  the person in the chat and to `brief.md`. No comment carries a signature line. `/task` knows its
  own comments in three ways:
  - by the ids it records in `brief.md`'s `posted:` line right after posting;
  - by a first line of exactly «طريقة التست» / «How to test». A lost id would otherwise send its
    own steps to `/fix-bug` as a tester's repro;
  - on older cards, by the `— /task` or `Ref:` mark.

  The briefs are pulled before any comment is read. The OK and every gate approval come from the
  person in the chat; a card comment can only answer the posted questions, since the plan is not
  there. A card parked at a gate is asked again on the refine page. The brief's header now carries
  `branch:` and `pr:`, so a card that QA returns finds its branch on any machine that has the
  briefs. Elsewhere, the PR whose body carries the card link names it. A question already on the
  card is never posted twice.
- **`scripts/task-briefs.py`** (new; project copy in `.claude/scripts/`). With the plan off the
  card, another machine could no longer rebuild it from the board. Each card's `brief.md` and
  `study.md` now travel on the project's own `task-briefs` branch, which shares no history with
  the code and whose commits say `[skip ci]`.
  - `pull` runs before a brief is read, and `push <card-key>` after every write.
  - A push builds on the branch's latest commit, so another machine's cards are never dropped.
  - An edit both sides made is a conflict: the branch's copy is written beside the file as
    `.remote`. The push is refused, and every pull repeats the conflict, until it is merged.
  - `push --all` follows every pull, so briefs written offline, or before the branch existed,
    reach the other machines.
  - It always works in the main checkout's `ops-local/refine/`, also when called from a card's
    worktree, and keeps `ops-local/` out of `git status` through `.git/info/exclude`. Briefs can
    never ride into a card's commit.
  - **A private board's unbuilt plans never reach a public repository through this branch.** The
    script settles this before any push, so every caller gets the guard:
    - `shareBriefs` in `.claude/task-flow.json` decides when present;
    - otherwise `gh repo view` reads a GitHub remote: a private or internal one shares, a public
      one gets nothing;
    - anything it cannot tell exits 4, and the person is asked once.
  - A card that cannot go (a conflict, an unmerged `.remote`) never holds back the others named in
    the same push.
  - A push that loses a race with another machine is rebuilt and retried, up to five attempts.
  - A refusing local pre-push hook, `core.hooksPath` (husky) included, is named as such. A server
    refusal is never blamed on it.
  - `path <card-key>` prints the brief's folder in the main checkout.
  - Pinned by `tests/task-briefs/run.sh`: 84 checks on scratch machines, a worktree, a fake `gh`
    and a bare remote. Four machines push at once. Each guard above was mutation-tested by hand
    while writing it: breaking it fails at least one check.
- **`study-before-build.md` § 0, § 7 and § 10:** the `task-briefs` branch is the record, and
  `ops-local/refine/` is its working copy. A shared `study.md` is reused. Only the questions are
  posted, with each answer under them in one line. A card briefed before this rule, whose brief
  never reached the branch, is rebuilt once from its old Plan, Answer, ✓ and Gate comments. That
  rebuilt brief is pushed, and its questions are not asked again.
- **`/merge-to` 1.2.1** finds the tester comment by its «طريقة التست» / «How to test» first line.
  `/do`'s routing row, `docs/REFERENCE.md` and the task-integration adapter coverage no longer
  describe the old finish comment.
- **business 2.1.1:** `/analyze-task` and `/expand-task --to-board` post no plan or ✓ comment, and
  push each filed card's approved brief instead. The card's description carries the story and its
  acceptance criteria, never the brief. A spec added to an existing card is recorded in its brief,
  which is set back to `awaiting approval`, so the next `/task` run studies the spec.
- `task-providers.md`: every comment verb returns the new comment's id, and every adapter's field map
  carries the comment `id`.
  `docs/TASK-PROVIDERS.md` and `docs/COMMANDS.md` were updated to match.

### A missing primitive goes where it can be built (2026-11-28)

`/setup-project --refine` re-reads the code and declares what is already there; it never writes
code. Commands sent a primitive the project lacks to it all the same: a token system, a wrapper,
a permission, a cache, an API or schema convention. The run then halted on the same line after
every refine. Behind it were three more gaps, each with the same effect:

- **A unit built on purpose was dropped on every setup run.** Phase 2.5 extracts an idiom only at
  three or more users. A new wrapper or gate starts with fewer, since the rows that halted for it
  are the ones that will use it.
- **No setup phase wrote `§ Tokens`, `§ API conventions` or `§ Schema conventions`.** Every ui-ux
  command halts without the first, and `/polish`'s API and schema detectors without the others,
  even in a project that has them.
- **`/polish` could not introduce what it exists for.** The skills it runs halted on a missing token
  system or convention, and sent the run to refine.

The fix:

- **`templates/snippets/decide-before-change.md` § 10** (new) is the one routing table. A halt for
  "the fix needs a primitive no oracle names" asks first whether the code has it:
  - **in the code** → refine declares it;
  - **not in the code** → the command that builds that kind, never refine:
    - tokens, envelopes, error contracts, missing states and naming → `/polish`;
    - the seven shared surfaces → `/unify-surfaces`; any other shared component →
      `/add-component`;
    - a shared helper → `/refactor` or `/add-feature`;
    - a cache, a queue or a store → `/optimize` or the pack fixer after its audit;
    - a security gate, validator or sanitiser → `/security-fix`; a permission a feature needs →
      `/add-feature`;
  - **a card first** when the primitive adds a moving part or has more than one reasonable shape;
  - **declared in the same commit** by the command that built it;
  - **never inside an alignment phase run**, whose oracle is fixed: park, close, build and declare,
    then unpark and run the phase again from the row.
- **`ai/declared-idioms.md`** (new, in the baseline) lists the units built on purpose.
  - **Every builder writes the row:** `/polish`, `/unify-surfaces`, `/add-component`,
    `/add-feature`, `/refactor`, `/optimize`, `/security-fix`, `/perf-fix`, `/ds-fix` and
    `/infra-fix`. Each also writes the unit's `_extracted-idioms.md` entry, marked
    `[declared: ai/declared-idioms.md]`.
  - **Phase 2.5 always extracts them,** whatever their number of users, under the minimal fallback
    and `--lightweight` too.
  - **`audit-setup.sh` C2di** (`scripts/check-declared-idioms.sh`, 17 fixtures) fails a run that
    drops one or holds a malformed row. A row counts as kept only on a
    marked line naming its exact path, or as `declared but missing` when the file really is gone.
    C2di also warns when a token file is on disk with no `§ Tokens`.
- **Phase 2.5 § Foundations** writes `§ Tokens` from the token source (`design-token-audit`
  grep 0), plus `§ API conventions` and `§ Schema conventions`.
  - **An axis is canonical** where one shape holds 80 % of the sites and 90 % of the files added in
    the last 6 months, the pair `convention-oracle` uses; otherwise it is written `split`.
  - **The person's `ai/api-conventions.md` and `ai/schema-conventions.md` win** over these measured
    sections. An axis known only from them renames nothing until the person confirms it.
- **`/polish` step 4.5** introduces a missing foundation.
  - **It asks first whether the code has it:** a token file the oracle does not list routes to
    refine.
  - **Otherwise it measures and puts the options on a decision card:** leave it, the shape most of
    the code uses, or a named standard. The card is kept in `ai/dynamic/decisions-pending.md`. It
    builds the pick and declares it.
  - **The axes that use it** wait as `awaiting decision`, and leave it marks them skipped.
  - **A dispatched run** returns `NEEDS_INPUT`, and `--plan` writes the card as `Decide first:`.
  - **The three skills** return their measurement to it instead of halting.
- **`/unify-surfaces` 1.1.0** routes a missing token system to `/polish`. An empty `§ Wrappers` is
  not a halt, since extracting the first wrapper is its job, and a wrapper it makes canonical is
  declared.
- **`/align`** and the align pack route a missing idiom by whether the code has it.
- **`/task` 1.9.1** names `/polish` among the commands that park on a decision card.
- **Packs:**
  - align 2.1.0, ui-ux 1.35.0;
  - backend 2.4.1, database 2.4.1, migration 2.0.3;
  - frontend 2.2.3, delivery 1.6.1, security 2.5.1;
  - performance 2.4.1, distributed-systems 2.1.1, infrastructure 2.1.1.

  The docs follow: `docs/REFERENCE.md`, `docs/COMMANDS.md` and the ui-ux tool-adapter coverage
  note.
- **Not changed:** the ui-ux sections `§ Surfaces`, `§ Breakpoints`, `§ Voice` and `§ Elevation`
  still have no setup writer. Without them a detector degrades with a warning; they halt nothing.

### Decide before you change — evidence, options, then the person's OK (2026-11-27)

Before this, the first solution that came to mind was usually the one built:
- `/optimize` applied architectural moves without asking;
- `/audit` inserted caches and breakers "where safe";
- the stop lines asked the person "yes or no?" about one proposal.

Nothing compared that proposal with leaving it as it is, priced it, or named what it delayed:
"opportunity cost" and "cost-benefit" appeared in no command.

- **`templates/snippets/decide-before-change.md`** (new; also in the repo baseline) — the decision
  every improvement goes through before code. That covers performance, refactor, scale, database,
  architecture and a new technology. The decision card holds:
  1. the measured problem, its source, and the target it misses — no number, measure first;
  2. where the cost is, the biggest first;
  3. two or three options, leaving it always one, each with cost (effort, new moving parts, monthly
     cost), gain (measured, or estimated with its terms), risks, undo and return;
  4. one label per option: quick win, major project, fill-in or money pit;
  5. what it delays;
  6. a recommendation with when to revisit it — on a tie the simpler option wins, and leaving it
     wins a tie with anything that adds a moving part.

  Then the person picks an option. After the build, the same probe runs again.

  The rules that hold everywhere:
  - **Leaving it** is dropped only when there is nothing to leave: a security, data-loss or
    correctness defect, a new project, or the how of a feature already approved. A performance or
    capacity finding keeps it, even when MUST FIX, and so does any other scale-blocker at a target
    the project has not reached.
  - **Each command has one store for its cards and picks.** It reads the store before asking, and
    under `/task` the brief too, so nothing decided is asked again unless its revisit trigger
    fired. `/upgrade-dep`, `/optimize-query` and the pack fixers use `ai/dynamic/decisions-pending.md`,
    keyed `<change>:<target>`, so a pick outlives the audit report that raised it. A read-only
    report lists a decided finding as decided.
  - **A dispatched run decides nothing new.** That covers a `/task` drain or any dispatch with an
    approved brief. It builds what needs no card and holds out the work a pending pick would
    change. It returns the cards as `NEEDS_INPUT`; `/task` asks the person, or parks the card.
  - **A pick that needs a primitive the project lacks** (a cache client, a queue, a store) builds
    it as part of the option, with its ADR. `/setup-project --refine` afterwards declares it as an
    idiom.
  - **A plan file never makes an unpicked card a step.** An unpicked card goes under
    `## Known unknowns` as `Decide first:`, never an Output, with the work it holds, and
    `/execute-plan` never resolves it. A pick given before the plan is written goes to the command's store.
- **`think-simplify-surgical.md`** (always-on rule): "surface tradeoffs" now says an improvement
  that adds a moving part, changes data at scale, moves responsibilities or raises cost waits for
  its card. It applies whether or not a command is running. Baseline: ~5988 of 6000 tokens.
- **`/optimize`** shows cards in two rounds:
  1. for the foundation moves, before the first edit;
  2. after the wave, for what the scan found that adds a moving part.

  Tactical, mechanical fixes stay silent. Cards and picks live in `ai/optimize/decisions.md`.
- **`/audit`:**
  - A new Phase 2c, summarised as step 3.5, turns the rows the snippet gates into cards and waits
    once. The picks go to `ai/audit/decisions.md`.
  - Phases 4–8, later runs of the multi-day flow, `--refresh` and `--re-audit` read the picks from
    that file.
  - `--plan-only` and `--plan` show the cards before the plan; an unpicked row reads
    `Decide first:`. `--assess` writes decisions that way in its narrative.
- **`/upgrade-dep` 1.1.0:** a major or a runtime upgrade shows a card once the guide says what it
  costs. The options are to stay, to take the newest version inside the current major, or to take
  the named major.
- **`/refactor`** says why it needs no card. **`/scaffold-project`** prices each stack per month and
  says how hard it is to leave later.
- **The stop lines** become cards:
  - `/perf-fix` (performance 2.4.0);
  - `/db-fix` and `/optimize-query` (database 2.4.0);
  - `/ds-fix` and `/design-system` (distributed-systems 2.1.0);
  - `/infra-fix` (infrastructure 2.1.0).
- **`@architect`** (delivery 1.6.0) returns a card when a design needs something the project does
  not run today. `/add-feature` stores it in `decision.md`, H2 shows it, and the record keeps it.
- **`/fix-bug`** (baseline, backend 2.4.0) shows a card when a fix needs something the project
  does not run today, with no "leave it" option.
- **`/task` 1.9.0** parks a card whose routed command comes back with decision cards (`parked at
  decision`). The pick goes into the brief, under the card's key (`<change>:<target>`, the same in every run),
  and into that command's store.
  The next dispatch builds it without asking again, on another machine too.
- **`study-before-build.md`:** an improvement task's brief carries its card.
- **`plan-flag.md`:** a plan embeds the picked option.
- **`review-action-plan.md`:** a read-only report marks a decision `Decide first:` instead of a
  settled fix.
- **The ADR template** opens with the evidence, lists what the decision delays, and has option 0:
  leave it as it is.

### Understand first, then build — study, brief, business rules (2026-11-26)

Measured on 40 real cards: 8 asked their questions after the build, 6 of those were reworked, 2 missed
the other places a change applied, 2 added scope nobody asked for, and the owner's answers were
written nowhere. The fix runs through every command on the way from an idea to code:

- **`templates/snippets/study-before-build.md`** — one study shared by all of them:
  1. the area's business rules;
  2. what exists in the code, and the precedent to follow;
  3. every place the change applies;
  4. existing data or new only;
  5. conflicts;
  6. all the questions at once, with options;
  7. a plain brief the person approves before any code;
  8. keeping the business rules files current;
  9. a feature record in the project;
  10. study once: `study.md` is written once and the design phases start from it instead of
      searching again, so the understanding is not paid for twice.
- **`ai/business-rules.md` + `ai/business-rules-history.md`** (repo baseline): how the business
  works today, area by area, each rule with where it is enforced, and an append-only log of every
  change with its card and PR. A task that changes a rule edits it in place and logs it. The
  business reviewers check both.
- **`/task` 1.8.0:**
  - **`refine`** studies every card in the pick lists, posts each one's brief and questions, moves
    cards with questions to `waitIn`, and prints one page to answer and approve at once.
  - **A drain builds only approved briefs.** "Assumed X, tell me if wrong" at the finish is gone,
    and no card reaches review with an open question.
  - **Every card leaves its record in the project:** `ai/features/<date>-<slug>/` holds the
    approved brief with its questions and answers, the design and the acceptance criteria, and
    `ai/features/_index.md` lists them all.
- **`/add-feature`** (delivery 1.5.0) and **`/fix-bug`** (baseline, backend 2.3.0) study and brief
  before code, and wait for the person when run directly.
- **`/analyze-task` and `/expand-task`** (business 2.1.0):
  - study the code before writing a story;
  - run without a `specs/` folder (they halted before);
  - file the stories on Trello, ClickUp, Jira, Linear or GitHub with `--to-board`.
- **`/audit --assess`** adds three sections to one whole-project report: business rules and flows,
  tests, and screens.
- **An independent review walked six real scenarios through these files and found 35 gaps. All are
  closed:**
  - **The drain:** it takes each card once and counts only built cards toward `--max`. An approved
    brief is the consent for H2 at T1 and T2. T3 parks the card at its gate.
  - **The handoff:** the approved brief, its answers and the study reach the command that builds,
    as `card=`, `brief=approved` and `record=`, with the files copied into the record folder.
  - **Ordering:** the rules files are written only in the build's commit, never during refine.
    Attachments, tests, ADRs and target-only rules are read inside the study, so their questions
    join the one list.
  - **Answers and approval:** an answer counts as approval only when it adds no work. A Bug card
    whose behaviour is a recorded rule asks "keep or change?" instead of being "fixed".
  - **Old text removed:** `/fix-bug`'s "just fix it", `/add-feature`'s open-question rounds after
    the brief, `/expand-task`'s low-confidence specs, and the always-loaded rule's "pick one"
    interpretation.
  - **`/task`'s own comments** end with `— /task`.
  - **The feature record** has four files, with one named writer each.
- **Six more review rounds, until nothing material was left:**
  - **Parking a card mid-build:** the worktree is kept, and the WIP is pushed only to
    `wip/<branch>`, so the card's branch and its PRs never carry it. `--resume=<run-id>` continues
    on the same machine; another machine starts over from the card's own branch.
  - **The board is the source of truth:** another machine rebuilds a brief from the card's `/task`
    comments.
  - **A comment that approves or answers** never makes a brief stale.
  - **`--plan`** embeds the brief and study, and lists the record and rules files. It hands back to
    `/add-feature --resume` or `/fix-bug --resume` for the phases an executor cannot run.
    `/execute-plan` can now run that hand-back.
- **`/suggest-features`** ranks this business's own goals, rules and repeated requests above the
  domain checklist.

### `/define-success --readout` — the review date gets read (2026-11-26)

Product pack 2.2.0. On the review date, `--readout <slug>` measures the metric and the
counter-metric that `/define-success` defined before launch. It applies the pre-committed rule as
written (keep, roll back or wait) and appends the readout to the definition.

### `/doc-refresh --user` — help for the product's users (2026-11-26)

Documentation pack 2.1.0. `--user=<feature>` writes how-to pages for the people who use the
product: one per task, in their language, with the screen's own labels, each step checked against
the code. `--user=<release>` writes a what's-new list from the release's cards and PRs, with no
internal names.

### `/triage-support` — one customer message to a decision (2026-11-26)

A new command in the product pack, installed per project. It finds the feature a customer message
is about in the code and sorts the message into BUG, SETTING OR DATA, HOW-TO, FEATURE REQUEST or
UNCLEAR, each with its evidence. It drafts the reply in the customer's language and never sends
it. For a bug or a request, it files a redacted card through `/task add`.

### `/task` 1.7.0 — `status`: where the work stands (2026-11-26)

`/task status [--since=7d]` is a project manager's read of the week. It covers the cards that
moved and the cards stuck in progress, the PRs (merged, failing, conflicting, unreviewed), CI on
each `prTo` branch, and the deploys with their reverts and hotfixes. It computes lead time, deploy
count, change failure and time to restore from those records; a number with no record prints `not
recorded`. It ranks the risks, with money, stock, status and permission paths first. It is
read-only and written to `ops-local/status/<date>.md`.

### `/triage-errors` — the daily production read (2026-11-26)

A new command in the observability pack, installed per project. It reads production errors for a
window from the error tracker or the log backend, and groups them. It sorts each group as NEW,
REGRESSED, RISING or KNOWN. For each group that is not known, it names the code line and the
release that brought it, and files a redacted Bug card through `/task add`. It is read-only on
production. The board is its memory: each card ends with a `Source:` line the next run searches
for. It can be scheduled with `/schedule … /triage-errors --yes`.

### The weekly pulse keeps the audits fresh; `/merge-to` writes the tester list (2026-11-26)

- **`/check-health` (code-quality 2.2.0)** reads three more audit reports beside quality and tests:
  `/audit-business`, `/security-audit` and `/perf-audit`. A missing report, or one older than 30
  days, is AMBER and names the audit to run. A new section says how to run it every week
  (`/schedule` or `/loop 7d`) and how to file its items with `/task add`.
- **`/merge-to` 1.2.0** writes one tester list per merge to
  `ops-local/merge-to/<date>-<target>-tests.md`. It holds each arriving card's how-to-test steps,
  taken from its `/task` tester comment, plus the scenario walk's open cases. Into the release
  branch, the list covers everything the integration branch brings, and `--dry-run` produces it
  before the decision.

### `/task` 1.6.0 — `add` turns a plan or report into cards (2026-11-26)

Every audit, `/roadmap` plan and `/walk-scenarios` sheet ends in a list of work, and nothing put it
on the board: `/task` only consumed cards. `/task add <source>` writes one card per item that ships
on its own. Each card has a `## Acceptance Criteria` section (the shape `/task` reads back), the
board's own labels and a source line. Duplicates already on the board are skipped. The cards go to
`task-flow.json`'s new `addTo` list, never a pick list, because a drain would start them unreviewed.
The run confirms once before creating anything; `--yes` skips the question. Each adapter in
`task-providers.md` gains a **create** verb.

### `/walk-scenarios` — a tester's walk through one flow (2026-11-26)

A new command in the testing pack, installed per project. It writes a flow's cases, the normal one
and the what-ifs, in nine families: wrong state, order and time, two at once, roles, boundaries,
outside failure, undo and redo, another feature in between, and a related record gone. It walks
each case through the code and says PASSES, BREAKS or UNCLEAR, with the line. It marks which cases
no test covers and writes a sheet a person can test from, `ai/scenarios/<flow>.md`. It writes no
test and no code. `/merge-to` 1.1.0 runs it with `--diff` on the flows the incoming PRs touch.

### Business reviewers run on every card (2026-11-26)

A role-by-role review of Refract found that the business pack's three judges never ran while a
card was being built: `/add-feature` dispatched code, security, performance, schema,
observability and UX reviewers, and `/fix-bug` dispatched code, tests and security. A status edge
nobody guards, money or stock that does not balance, and a forward action with no inverse were
only caught by a manual `/audit-business`.

- **`/add-feature` (delivery 1.4.0)**, at T2 and T3, each when its signal fired:
  `@workflow-integrity` when the diff writes a status, `@domain-model-auditor` when it moves money,
  stock or a balance, and `@business-auditor` when it touches a forward action that has an inverse.
- **`/fix-bug`**, both the baseline and backend 2.2.0, dispatches the same three by the area the
  bug is in.

### `/merge-to` — merge on the person's word, the combination checked first (2026-11-26)

On a real board, 7 cards were built in parallel, each on its own branch with its own green tests.
Merged together on the integration branch, they held 6 defects that existed only in the
combination: a conflict resolved with one text rule across files, a card built without a rule
that only the integration branch had, two cards each right alone and wrong together, and status
events from different days combining into wrong outcomes. The full test caught 1 of them. 5 had
no test that could fail.

`/merge-to <target> [<PRs>]` is a new global command, level D (typed by a person only). It merges
the PRs you name, in numbers or in words («اللي فتحتها» / "the PRs you opened"), and before any
merge it:

- orders them by migration name, and renames an incoming migration that would sort before one the
  target holds (never one the target holds);
- resolves conflicts on a `merge/<branch>-into-<target>` branch: the card's own commits are
  cherry-picked, files are resolved one by one, generated files are regenerated, and counts are
  recounted;
- runs the tests the incoming diff reaches on the combined tree, and the testing pack's
  `coverage-gap` over the incoming diff;
- reviews every earlier PR on the target that touched the same code, read-only, and reports a
  finding only with a concrete scenario.

It never deploys and never runs the full suite. The target branch is the memory, so merges days
apart see each other. `/task`'s `conflictBranch` now cherry-picks the card's commits too.

The global description budget goes from 10700 to 10900 for its 196 characters. Claude Code lists a
level-D command at 0 characters, but the generated adapters for other tools list it in full.

### `/task` 1.5.0 — target-branch changes, parallel cards, conflict checks (2026-11-25)

Three gaps found while draining a real board, where cards branch from `origin/main` and PR into
both `staging` and `main`:

- **Phase 3 reads what a PR target already changed.** It runs `git log <branchFrom>..origin/<target>`
  over the files the plan touches, reads the target's version of each changed file, and names in
  the plan every target-only rule the card must respect. The branch is still cut from `branchFrom`.
- **Cards in parallel** (only when the person asks) each get a brief that names the other cards in
  flight and the files and flows they touch. Two cards on one flow know about each other, and
  each PR body names the seam.
- **A conflict is resolved file by file**, never with one generic text rule. Afterwards, the
  specs of every resolved file run, along with the rules a merge breaks without a conflict
  marker: locale key parity and migration order. Static checks alone do not count as proof.

### `/task` 1.4.0 — questions get their own comment on the card (2026-11-25)

On a real board, a question asked inside the finish comment sat under the test steps, and the
card owner missed it. `/task` now posts two comments:

- **The tester comment** holds what changed, the AC list, how to test it and a reference line. It
  is kept short.
- **The questions comment** follows it, and only when something needs an answer: an unanswered
  question on the card, a conflict the newest statement settled, an assumption made where the
  card was silent, or a card too thin to verify. It has one numbered question per line, and each
  says what was done meanwhile.

With nothing to ask, there is no second comment. «من غير كومنت» posts neither, and the report
to the person carries both.

### The Stop gate blocks once per tree (2026-11-20)

Measured on a real repo after `/setup-project --refresh`: the project's stage-2 command refuses an
uncommitted tree, the agent was waiting for the person's yes to commit, and `verify-gate.sh`
blocked the stop 9 times on the same tree, re-running the tests each time, until Claude Code
overrode it.

- On the stop that follows a block (Claude Code's `stop_hook_active`) with nothing changed since,
  `gate-check.py` lets the stop through and tells the person why. A changed tree, or a new turn's
  stop, runs the gates again. The last block's tree is kept in the git dir
  (`refract-stop-block`), so each worktree has its own.
- A FAIL that cites no `file:line` now prints its output's last lines. Before, the report said only
  `exited 1`, and the cause (`tracked files are modified — commit first`) was only in the evidence
  file.

### `ops-local/` — one gitignored home for what is local only (2026-11-20)

`code-quality.md` sends local-only tools, notes and state to `ops-local/` at the repo root,
gitignored on first use, instead of `~/Downloads` or a scratchpad that gets wiped; a script used
twice moves into the repo; a secret is handed over through an empty file there and checked by
prefix and length, never printed. `/scaffold-project` writes the line into a new `.gitignore`.

### `/task` reads and writes ClickUp (2026-11-20)

- **`clickup` adapter** in `templates/integrations/task-providers.md`: refs `app.clickup.com/t/…` and
  `clickup:<id>`, `next` over a list's statuses, comments paged back past the newest 25, status
  moves by the list's own status names, checklist items ticked. **REST first**, over a personal
  token (`CLICKUP_API_TOKEN`): ClickUp's official MCP signs in by OAuth only and is capped per day by
  plan (100 calls/day on Free), which one drain can spend.
- `priorityLabels` matches ClickUp's native priority (urgent / high / normal / low), so
  `["urgent", "high"]` ranks the queue with no tags. Written from the API reference; the first real
  run checks the field names.

### Lessons from a real product repo: cleanup that runs, a memory floor, a wave that survives (2026-11-20)

Each item below is a rule a product team wrote after it hurt, compared against what Refract shipped.

- **`/ship --cleanup` could never run.** It told the agent to `git branch -D`, which
  `guard-destructive.sh` blocks and `settings.json` denies. It now removes a clean worktree first,
  deletes with `git branch -d` (which refuses unmerged work), keeps a dirty worktree, and lists the
  squash-merged branches that need `-D` for the person to run.
- **`test-lane.sh run` has a memory watchdog.** Below `CLAUDE_TEST_LANE_MIN_FREE` percent free
  (default 10; 0 turns it off), it stops the run's whole process group and exits 76 with what to
  lower. Taking turns kept agents apart; it never stopped one sharded e2e run from freezing a
  24 GB laptop.
- **`guard-destructive.sh`** blocks `pkill -f` and `killall` (they hit another session's test run;
  stop a process by its PID), and a `git stash -- $(…)` or `git diff -- $LIST | git apply -R`
  whose list may be empty (the whole tree is stashed or reverted). 7 new fixtures.
- **`think-simplify-surgical.md`**: start only on an explicit yes — praise, a question or a forwarded
  report is not one, and "I'm closing" means launch nothing; and every claim in an answer cites its
  evidence or says `GUESS:`.
- **`code-quality.md`**: no `git add -A` / `-u` / `.` and no write-mode formatter beyond your own
  files — another session may share the checkout.
- **`feedback-learned.md`**: `Lasts: standing | session-only`; one explicit "always" makes a rule
  candidate at once; a newer statement supersedes an older one; and a one-session permission
  ("merge it tonight") is never written down where a later session could read it as standing.
- **`templates/snippets/agent-fanout.md`**, cited by `/audit`, `/optimize`, `/align`, `/polish` and
  `/unify-surfaces`: findings appended per agent as found, shared state (git, shared DB, generated
  files) kept with the orchestrator, the cap dropped to 3 near the usage limit, a dead agent's files
  and worktree read before re-dispatch. `/catchup` names other worktrees holding uncommitted work.
- **`/task`** checks whether the card overturns a test or an ADR already in the repo and asks one
  question per conflict before starting — found at the release gate, the same conflict cost two
  re-gates.

### Test level: one word decides how much a build run tests on this machine (2026-11-20)

- **`test-level.py`** (`templates/repo-baseline/.claude/scripts/`, global copy in `scripts/`) reads
  one word from the end of a request: nothing said runs the tests the change reaches (`stage2`);
  «جاهز» / `ready` adds stage 1 (lint, format, typecheck, build), and `test-level.py mark` then puts
  a GitHub commit status on the tested commit — refused unless the last run was a green `ready` on
  exactly HEAD's tree, clean and pushed. Not a PR label: a label stays through the next push and
  lets the untested commits after it ride it. The mark is posted before CI can start: an open PR
  becomes a draft, the branch is pushed, the commit marked, and only then is the PR opened or made
  ready — a mark that lands after the push's run began saves nothing; «من غير تيست» / `no-test` runs nothing here; «تيست كامل» / `full` is
  the full run and is never reached unless named. The project supplies the commands in
  `.claude/testing.json`; without it nothing changes. A bare "full" ending a build command's prose
  is not a level — it ends too many sentences.
- **`templates/snippets/test-level.md`** is the contract every build command follows, cited from the
  standards gate: writing tests is independent of the level, a red stage stops the task, the level
  is never raised on its own, a test row the level did not run closes `SKIPPED — unverified`, and
  local results go to the person, never to a PR or a tracker. `/fix-bug`'s regression test still
  runs red then green at every level — without the red record the fix is a claim.
- **`gate-check.py` G1** runs the level's stages in a project with `testing.json`, instead of the
  whole suite at every Stop; `no-test` records UNVERIFIED, never PASS.
- **`/task`** takes the level for a whole drain, passes it as `--test=`, marks the tested commit under `ready`,
  and «من غير كومنت» / `--no-comment` stops its card and PR comments. `/do` forwards the level.
- **Tests go where their subject is already tested.** `testing-principles.md` and `@test-engineer`:
  search the test tree first, add a case to its subject's file, a new file only for a new subject,
  never an assertion twice, never delete an auth / tenant / money / migration test to tidy.
- `tests/test-level/run.sh` pins all of it — 49 checks, the mark's five refusals and a control included — and is in `quality-gates.yml`.

### `/task`: priority labels, and a branch and PRs per card (2026-11-16)

- **`priorityLabels`** in `.claude/task-flow.json` lets a label jump the queue. `next` takes a card
  carrying the first label before one carrying the second, and both before unlabelled cards, from
  any pick list; within one rank the `pickFrom` order and the card's position still decide. Before
  this, the only way to say "this first" was dragging the card to the top, which the next card
  added above it undid.
- **`git`** gives every card its own branch cut fresh from `branchFrom` (in its own worktree when
  `worktree` is set), pushes it after Phase 6 and opens one PR into each `prTo` target. `/task`
  never merges them. A conflict with a target is resolved on a `conflictBranch` cut from that
  target, never on the card's branch, so the target's history does not ride into its other PRs.
  A refused push or PR prints the exact lines and is recorded as `pr=FAILED(<reason>)`. Without
  `git`, a run commits wherever the session stands, as before.

### `lint-rg-parses.sh`: a gate that passed or failed on filesystem walk order (2026-11-07)

Every array variable was bound to `.` before a prescribed `rg` ran, and every scalar was left empty.
Empty, `"$B/$f"` is `/`, so `event-contract-scan:188` walked the whole filesystem until it found a
match or reached the 20s limit: green on 27566f87, red on a5fe081b, same file. Scalars and positional
parameters are now bound to `.` as well. `tests/validators/lint-rg-parses.sh/` pins it, with a
`good/` case whose regex cannot match its own source and a `bad/` case for a rejected `--type`.

The gate also stops skipping in CI: with `CI` set, a missing `rg` is now a failure, not a `SKIPPED` and
exit 0, which is how it spent four weeks in the workflow checking nothing.

### README: a demo GIF, and three claims that no longer held (2026-11-07)

- **`assets/demo.gif`** sits under the badges: a real `sync-to-global.sh --apply` against a scratch
  `HOME`, then the same `/audit` in each tool's native format. Long lists are elided and paths
  shortened, and the frame says so.
- **"Fifteen global commands" → sixteen.** `/upgrade-dep` had shipped without reaching the README
  table, `assets/command-map.svg` or the `docs/INSTALL.md` route table.
- **"Every command supports `--plan`" was false.** Six global commands and 29 pack commands do. The
  example moved from `/audit --plan` to `/optimize --plan`, since `/audit` spells it `--plan-only`.
- **`/refine-prompt` is not path-free any more:** it cites `templates/snippets/interview-loop.md`, so
  the "only one that cites none" claim and the README's "works standalone" are gone.

## [3.0.0] — 2026-11-02

First tagged release since the public launch as Refract. Everything below this heading down to
[2.16.0] ships in it.

### CI green again, and the figures a visitor reads first (2026-11-02)

- **`quality-gates` was red from 21130f06 (2026-10-18) to b35e231e.** `ubuntu-latest` ships no
  ripgrep: `migration-reachability.sh --lint` exits 4 without it, so the `good/deadfeat` fixture
  failed on every run, and GitHub skipped the 70-odd steps after it. The workflow now installs rg.
- **`lint-rg-parses.sh` had never run in CI** — it skips with exit 0 when rg is absent. Its first
  real run, on Ubuntu's rg 14.1.0, found three prescribed commands that error before searching
  (an exit 2 the agent reads as zero hits): a nested brace glob in backend `wire-format-scan`, and
  `--type vue` (built in from rg 15 only) in frontend `api-contract-sentry`. backend 2.1.1,
  frontend 2.2.2.
- **README badges said 23 packs and 153 commands** above a table saying 24 and 184.
  `verify-readme-stats.sh` now checks the tools / packs / commands badges; `bad/stale-badge`
  pins it.
- `.claude-plugin/plugin.json` and `marketplace.json` move from 1.0.0 to 3.0.0 so the plugin,
  the tag and this file name the same version.

### `/scaffold-project`: an identity instead of a default skin (2026-10-25)

A real run (`/do` → `/scaffold-project` for a bilingual Egyptian fashion-store homepage, Arabic first) produced a page the owner called "simple": Inter, one orange hue, grey boxes where the photos go. The command was built to do exactly that, and its preamble called it "beautiful by default".

- **Identity shapes** (`static-content`, `commerce-fullstack`, `mobile-app`, any public front page) now get a visual identity from the brief at the Phase 2b gate: an idea, faces with a reason per script, colour roles, shape, imagery. It reuses `studio-process.md` Step 1 and Step 3 rather than restating them. The first page is the front page in that identity, never grey photo placeholders. App shells keep the neutral kit.
- **Scripts**: Inter has no Arabic, Hebrew, Devanagari, Thai or CJK glyphs. Every locale now gets a face that covers its script, plus `lang` and `dir`.
- **Versions**: the stack preset table carried majors that had gone stale (Astro 5; the registry ships 7). Majors are gone from it; Phase 3 pins the newest version every wrapping tool supports, after TypeScript 7 broke both `astro check` and `typescript-eslint`.
- Validation checks the front page per locale for H1, `lang`, `dir`, no horizontal scroll and no grey placeholder. When the brief asks to impress, the Next line points at `/art-direct --studio`.
- **Astro under an agent**: Astro 7 backgrounds `astro dev` / `astro preview` when it detects an AI agent, which makes a Playwright `webServer` exit early. The Astro stack note now prescribes `astro preview --ignore-lock`.

### Two ideas borrowed from Ponytail and Superpowers (2026-10-25)

Popular Claude Code plugins were compared against Refract (superpowers, ponytail, claude-mem, obsidian-skills, frontend-design, canvas-design, code-review, ui-ux-pro-max). Most of what they do Refract already does. Two ideas were missing:

- **The `shortcut:` comment** (from Ponytail, MIT). `rules/think-simplify-surgical.md` § 2 now asks for a one-line `shortcut: <the limit>, <when to upgrade>` comment beside a shortcut with a known limit, and adds the reuse order (codebase helper → standard library → installed dependency → new code). `precedents/code-quality.md` § 93 tells the verifier such a shortcut is a decision, not a finding, unless the repo's stated load already crosses the limit or the shortcut drops trust-boundary validation, data-loss error handling, security or accessibility.
- **A spec check per row in `/roadmap --build`** (from Superpowers' two-stage review, MIT). Green tests prove the code works, not that it is the row. A fresh read-only sub-agent now reads each row and its diff, without the builder's summary, and reports what is missing and what is extra. Missing work goes back to the builder once, then the row is `blocked`. The phase gate and the run summary carry the result.

### ui-ux 1.34.0: a studio lane for asks to impress (2026-10-21)

A real website job showed that the ui-ux flow measures hygiene and calls it quality. Three `/art-direct --reimagine` directions scored 24–25 of 26 on `design-score` and were all rejected by the owner. A studio process (one concept taken deep, judged by an independent critic that only sees screenshots) reached 8/8/7/7.5 in three rounds.

- `/art-direct --studio` and `templates/packs/ui-ux/references/studio-process.md`: strategy brief → reference study + 10-rule craft bar → one concept + moodboard → guardrails → critic loop (exit at all ≥ 8 plus "impress the executive" and "top studio" both yes, at most 3 rounds) → owner notes. Includes 20 craft pitfalls.
- `design-score` reports `hygiene NN/26` and `impression: not-measured`, and routes "is it impressive?" to the critic loop.
- `/design-first` routes an ask to impress ("premium", "award-level", "make it beautiful", «فخم») to `--studio` whatever the test verdict. `ui-sweep.md`'s map, `/design-review`, `creative-director`, `docs/COMMANDS.md` and `docs/REFERENCE.md` are updated to match.

### Track B Phase 6 (steps 0–2): one agent per name, domain reviewers become lenses (2026-10-19)

Phase 6 folds 126 agents toward a 20-role roster (`sdlc-architecture-proposal` §3.3). Its rule is
that a specialist merges into a role only when the merge is **earned**: recall and decoy precision
must hold at pass^3 against the pre-merge agents on a seeded fixture. Steps 0–2 do the plumbing and
the merges that need no recall gate. The measured clusters (security, code-review, performance,
schema, ux, `/audit`) are steps 3–5 and are recorded with their own pass^3 numbers, not here.

- **Lenses are an install kind.** `templates/packs/<p>/lenses/` and `templates/domains/<d>/lenses/`
  install to `.claude/lenses/`. A lens is the knowledge a roster agent reads by path, named in that
  agent's generated `## Lenses` block (`scripts/gen-boundaries.py`). A brief that names a lens the
  reviewer cannot open returns `BLOCKED(lens missing)`, never a silent pass.
- **35 domain reviewer agents became lenses** (`templates/domains/<d>/lenses/<d>-review.md`). Each
  is read by the roster reviewer in the domain's `_version.json` (`reviewer`, `fallback`), and each
  domain is bumped one minor. 33 of the 35 agents were dispatched by nothing before the change.
- **One agent per name.** `scripts/install-claim.sh` makes a same-name, different-content agent or
  lens from two packs in one install run a hard fail (exit 4, nothing of the second pack copied).
  Before this, install order picked the winner without a word. The four twins it found are resolved:
  - domains/auth `auth-reviewer` → a lens; the security pack's agent keeps the name;
  - domains/multi-tenant `tenant-isolation-reviewer` → a lens; same;
  - testing `test-engineer` → `testing/lenses/test-craft.md`, read by delivery's `@test-engineer`;
  - repo-baseline `knowledge-curator` removed; the learning pack's agent is the only one.
- **`scripts/_agent-merge-map.json`**: every retired-or-planned agent file with its role, lens,
  gate, status (`planned | merged | kept`) and the git blob ids of every version Refract shipped.
- **Existing installs migrate on refresh.** `scripts/retire-merged-agents.sh` runs from
  `run-preflight.sh` (every mode except CREATE, after the Phase-0 backup, before the study).
  - An installed copy of a `merged` agent whose blob id is listed is moved to
    `.claude/backups/retired-agents/`. While the name ships nowhere else, a short stub under the
    old name says what replaced it (`renamed: @payment-reviewer → @code-reviewer (lens
    .claude/lenses/payment-review.md)`); the stubs are kept for one release.
  - An owner-edited copy is kept and reported `EDITED … merge your edits there by hand`.
  - A run with nothing to do writes nothing. Tested by `scripts/test-retire-merged-agents.sh`
    (25 assertions, failing first on a staged install).
- **New roster agents.** delivery `performance-reviewer` and `operability-reviewer` are judge shells
  that dispatch nothing yet. devops `platform-engineer` is the infrastructure writer, dispatched by:
  - `/add-ci` and `/dockerize`, for Phase 4;
  - `/k8s-generate` and `/provision-tier`, for Phase 4, when the devops pack is installed;
  - `/add-feature` P6, for infra tasks.

  Inside an open run it is the only writer of CI / container / IaC paths: `ownership-guard.py`
  denies them to every other agent once the agent is installed. Without the devops pack every
  caller prints `HANDOFF UNROUTED (devops not installed)` and falls back as before.
- **OD-7.** `detect-tracks.sh` adds ui-ux whenever frontend is selected, as a post-condition with a
  stack-conformance test over every fixture. The a11y review therefore always has a home.
- **Agent descriptions ≤300 chars, trigger first.** The fullstack agent listing fell 34% (~7,002 →
  ~4,639 tok), and fullstack base context fell from ~21,968 to ~18,809 tok (part of that from other sessions' rule trims).
- **New gates, ratcheted.**
  - `lint-dispatch-graph.sh` (D1 dangling, D2 retired, D3 unguarded cross-pack, D4 untyped,
    D5 lens wiring).
  - `gen-boundaries.py --check`: generated `## Lenses` / `## Boundary` blocks. Every roster agent
    on disk carries a Boundary block except the six whose clusters are under benchmark; debt 97 → 86.
  - `lint-fixture-leakage.py`: agents, domains and references no longer quote a benchmark
    fixture's seeded file and line; 73 → 11 legacy hits, the rest on files under benchmark or
    outside agent text.
- **Step 1 (align)** was measured at POST pass^3 and reverted. Recall held at 9/14, but one decoy
  was flagged (1/7 vs 0/7). The PRE text was leakier than POST, so the result is recorded as
  inconclusive: `align-evidence-auditor` stays and its lens is staged unread (`status: kept`).
- **Docs.** `skills.sh.json` lists every shipped skill. `docs/COMMANDS.md` gives the right flags
  for `/analyze-complexity` and `/audit-knowledge` (read-only, no `--fix`) and has entries for the
  batch 7–8 and Phase 7 commands.

### Track A batch 8: ai-engineering, data-engineering, finops and algorithms become detector packs (2026-10-19)

Before this batch the four packs reviewed by reading: an LLM feature's budgets, a warehouse load's
increment, a bill's owner and a loop's growth class were judgements with no runnable step. Each
class now has one owning detector with a pre-flight or a stdlib engine (`--self-test`, all four run
by `test-validators.sh`), a coverage block, a refute step and a failing-first oracle. Per-pack
detail is in each pack's `CHANGELOG.md`.

- **ai-engineering 2.0.0** — one call-site inventory (`llm-sites.py`, dated `model-lifecycle.tsv`)
  under `llm-gateway-audit`, `prompt-audit`, `eval-run`, `retrieval-eval`, `vector-index-audit`;
  `/ai-audit` read-only, `/add-ai-feature --from-audit`. Fixture `llm-assist` (172 seeds, 23 decoys).
  V510–V539.
- **security 2.5.0** — `llm-trust-scan` and `mcp-server-scan` own the LLM trust boundary, judged by
  `@llm-security-reviewer`; the four sink detectors read `completion-sources.txt`;
  `data-exposure-scan` §6 gains an AI log lane.
- **data-engineering 2.0.0** — `model-graph.py` and ten detectors (six new, four rewritten);
  `/audit-data-quality` read-only, `/data-fix`. Fixture `data-pipelines` (132 seeds, 37 decoys).
  V540–V569.
- **finops 2.0.0** — `guardrail-scan`, `allocation-scan`, `spend-path-scan`, `storage-growth-scan`,
  `egress-trace`, `candidate-pricing`, `bill-lane.py`; `/cost-review` audit,
  `/cost-guardrails --from-audit`. Fixture `cost-leaks` (64 seeds, 27 decoys). V570–V589.
- **algorithms 2.0.0** — `complexity-scan` (`algo-sites.py`), `algorithm-contract-scan`,
  `numeric-stability-scan`; `/analyze-complexity` read-only, `/design-algorithm --from-audit`.
  Fixture `algo-defects` (54 seeds, 12 decoys). V590–V609.
- **Integration.** `refute-before-report.md` lists the data-engineering, finops and algorithms
  precedents; `finding-verification.md` §4 points at the AI trust precedents; `ownership.json` gains
  27 rows (security 7, ai-engineering 7, finops 7, algorithms 6) and the `iac-cost` COST-12 note.
  Setup: `detect-signals.sh` produces `paid_api_detected` and `numeric_or_geo_lib_detected`;
  `detect-tracks.sh` selects finops on a paid API with no IaC; the preflight suggests
  `--include=algorithms` and warns on a stale model-lifecycle table. Global `/audit` dispatches
  `/cost-review --whole-repo` and the `/analyze-complexity` ledger; performance `request-path-scan`
  §11 becomes the fallback for super-linear work; boundary lines in database, business,
  distributed-systems, backend, code-quality and the data-pipeline / reporting overlays;
  observability cost lines name `candidate-pricing` §0; `doc-drift-scan` gains two claim types.
  The finops rule was condensed (~2,156 → ~1,118 tokens) and `test-rule-loading.sh` holds the
  data-engineering rule to data samples.

### Track A batch 7: product, business, documentation and learning become detector packs (2026-10-19)

Before this batch the four packs reviewed prose and wrote knowledge, but none could prove that a
shipped feature was finished, that a money rule was the business's rule, that a doc still matched
the code, or that the AI knowledge layer still matched the repo. Each class now has one owning
detector with a runnable pre-flight or a stdlib engine (`--self-test`), a coverage block, a refute
step and a failing-first oracle. Per-pack detail is in each pack's `CHANGELOG.md`.

- **product 2.0.0** — `feature-surface-scan` (`surface-map.py`), `tracking-plan-scan`
  (`event-inventory.py`), `entitlement-consistency-scan`; `launch-readiness` as a 21-rule scorecard
  (`readiness-score.py`); `/audit-requirements --spec|--repo`; `/product-fix`. Fixture `launch-gaps`
  (59 seeds, 16 decoys). Proof oracles V409–V429.
- **business 2.0.0** — `pricing-rule-scan` (renamed from `pricing-tax-audit`), `tax-invoice-scan`,
  `ledger-scan`, `report-scan`, `lifecycle-scan` (`status-graph.py`), `check-business-coverage`;
  `/audit-business` and `/business-fix`; `audit-funnel-completion` folded into
  `/suggest-metrics --funnel`. Fixture `business-rules` (114 seeds, 37 decoys). V450–V489.
- **documentation 2.0.0** — one claims engine (`doc-claims.py`) under `doc-drift-scan`, plus
  `doc-structure-scan` and `doc-sample-scan`; `/doc-refresh` writer / `--audit` / `--from-audit`;
  a safe container lane for `quickstart-verify`. Fixture `doc-drift` (76 seeds, 22 decoys) staged
  with its release history by `benchmarks/run.sh`'s new `Stage with: --history`; the engine's rows
  are pinned in CI by `tests/doc-claims/run.sh`. V430–V449.
- **learning 2.0.0** — `knowledge-ref-scan`, `knowledge-fact-scan`, `memory-hygiene-scan`,
  `decision-record-scan`, `context-load-scan`, each with an engine; `/audit-knowledge` read-only,
  `/refresh-knowledge --from-audit`. Fixture `stale-knowledge` (59 seeds, 26 decoys). V490–V509.
- **Integration.** `refute-before-report.md` lists the product, business, documentation, learning
  and ai-engineering precedents; `ownership.json` gains 24 class rows (product 5, business 7,
  documentation 12). Global `/audit` dispatches the business, readiness and documentation lenses;
  `/roadmap` starts from `feature-surface-scan`; cross-pack hooks in code-quality (money policy),
  database (tax jurisdiction), backend (lifecycle graph, business routing), security (AI context
  files in `sast-scan` and `secret-scan-method`), testing (a jqwik licence caution) and the eight
  business domain overlays. The setup audit's C2f settles freshness by an extraction content stamp;
  the session-start hook names a sink format it cannot read; Phase 4.7 appends failure themes to
  `ai/failures/_index.md`. New gates: `validate-pack-consistency` check 10 (every pack skill
  declares `kind: skill` and its pack; 17 older skills backfilled) and `lint-tool-scoping` rule 5
  (a command that dispatches an agent needs `Task`; 10 commands fixed).

### Track A batch 6: migration and align become detector packs (2026-10-18)

Before this batch the migration pack compared V1 and V2 by counting primitives (a guard moved
from one route to another passed) and its validator could not read the ledger the pack documents;
the align pack had no detector of its own, ran other packs' security/perf greps, and auto-accepted
token visual diffs. Each class now has one owning skill with a runnable pre-flight, a coverage
block, a refute step and a failing-first oracle. Per-pack detail is in each pack's `CHANGELOG.md`.

- **migration 2.0.0** — `paired-inventory` (`pair-inventory.py`: the same 11-lane extraction on
  both trees, set diff, calibration on a clean pair, paired/solo/record modes, never writes into a
  tree) and six detectors (surface, semantics, side-effect parity; data-cutover-orchestrate
  rewritten with fenced write flip, reverse path and point of no return; cutover-routing;
  parity-proof with V1-pinned test integrity). `/compare-v1` is the audit, `@parity-auditor` the
  judge, `/find-and-fix --from-audit` the fix loop. Fixture `port-pair` (Laravel 11 → Nest; 92
  two-anchor seeds, 36 decoys; the clean pair calibrates to 0 on every lane) + `port-pair-solo`.
- **migration 2.0.1** — a Supabase V1 lane and the fold-back from a read-only run of a real
  Supabase → Nest port: route-join over explicit pair-map rows, V2 permissions / RLS / side effects /
  jobs / errors / enums resolved, money lane keyed on money operands.
- **align 2.0.0** — a convention oracle (enforced / written / generated / contested; a majority
  only proposes), four new detectors, `align-detect` as the AL-01…34 dispatcher, an EQ/VC/FN proof
  ladder in `align-sweep-gate.py`, `/align-scan` as the read-only audit, a 17-check gate. Fixture
  `convention-drift` (47 seeds, 24 decoys, 14 fix-runs gated in CI).
- **Cross-pack:** backend 2.1.0 `dto-types.py --routes/--enums`; database 2.3.0 `schema-map.py`
  laravel lane; frontend 2.2.0 `catalog-parity.py --v1`; testing 2.3.0 `gated-suites.tsv` per CI
  job; ui-ux 1.33.0 `token-map.py`.
- **Hidden commands fixed.** A skill and a command with the same name resolve to the skill
  (Claude Code docs, 2026-10-18), so `/threat-model`, `/secret-scan`, `/log-tail`, `/endpoint-test`
  and learning's `/detect-drift` were unreachable. The skills are renamed (`*-method`,
  `align-detect`) and `validate-pack-consistency.sh` now fails any command/skill name collision.

### Real-repo detector fixes for batches 1–3 (2026-10-15)

Batch 1–3 packs were run read-only against a real NestJS + React monorepo. The runs found
defects in the detectors themselves: greps that failed silent, missed whole classes, or drowned in
noise; a pre-flight that wrote into the audited repo; a script that called GitHub during an offline
pre-flight. Every request was reproduced on that repo and on `benchmarks/fixtures/*`, fixed and
re-measured; no seeded fixture hit was lost. Per-pack detail is in each pack's `CHANGELOG.md`.

- **ui-ux 1.32.0** — `ui-state-scan` no longer fails silent on a large repo (a 1,718-name PCRE2
  alternation made rg exit 2 unchecked; consumers 2→454); `state-matrix-lint.py --repo=.` reports
  the STATES gap.
- **frontend 2.1.0** — new a11y lanes (orphan labels, label-text ids, tooltip triggers on
  non-focusable hosts); `catalog-parity.py` resolves template-key heads; data, routing, SEO, i18n
  and perf greps re-measured.
- **database 2.2.0** — `schema-map.py` reads MikroORM's snapshot and replays later migrations; it
  feeds index-coverage, schema-integrity, query-shape, schema-diff (new static mode) and
  schema-consistency; `transaction-scan` 8b no longer writes a fixed temp file.
- **testing 2.2.0** — `claims.py` rewritten (1,734→2 false UNCLAIMED); `oracle-check.py` gains a
  precedent column and a self-test.
- **performance 2.3.0** — new lane for side effects that run before a cron's fleet lock.
- **code-quality 2.1.0** — `rank-source-files.py` resolves per-app tsconfigs and workspace exports
  (integrator #44); `build-graph.py --no-cache` keeps `architectural-diagnosis` read-only;
  offline `clones.py` for `duplication-scan`.
- **devops 2.0.3 / repo-baseline** — `ci-graph.py --required` is offline unless `--online` (or
  `CI_GRAPH_ONLINE=1`) is passed; callers updated.
- **security 2.4.0** — misses that hid real findings: multi-line `create secret --from-literal`
  (0→8), one cache password across differently named Secrets, template-literal SSRF hosts, error text
  copied through helpers, config-object query credentials, idempotency keys built from request-line
  fields (the root of two real HIGH findings); offline modes for ci, deps and secret history. New
  lanes seeded in `vuln-fullstack` and `infra-ops` with a decoy each.
- **repo-baseline `module-boundaries.sh`** — reads the nearest per-app `tsconfig`/`jsconfig` and
  workspace package exports, so a monorepo's aliased imports are checked instead of passed silently
  (0→105 of 105 on a real repo sample); it carries 15 functions AST-identical to
  `rank-source-files.py` (a test fails on drift), stays fail-quiet, and parses the module catalog with
  one `awk` (a 93-row catalog: 7.6 s → 0.6 s per write).
  It also reads a hand-written catalog whose headings name a source root (`` ## apps/api (`apps/api/src/`) ``)
  and whose paths are relative to it: a row joins its root only when the path does not exist as
  written and the joined one does, rules under a rooted heading bind that section, and a name shared
  by two sections is enforced only where it is unambiguous. `/setup-project` 4.4a and
  `extract-codebase-overview` now require repo-root-relative paths.

### Track A batch 5: service contracts and distributed delivery become detectors (2026-10-14)

Before this batch the backend pack's correctness review was `@api-reviewer`'s prose floor plus four
shell probes that could not answer what they asked, and the distributed-systems pack had two skills
and no detector: validation that never ran, errors answered 500, money leaving as a float, acks
before the effect, enqueues outside the transaction, stacked retries and lock releases without an
owner check were found, if at all, by reading. Each class now has one owning skill with a measured
pre-flight, a version gate read from files, a coverage block, a refute step and a failing-first
oracle. Per-pack detail is in each pack's `CHANGELOG.md`.

- **backend 2.0.x** — six detectors (`validation-boundary-scan` with `scripts/dto-types.py`,
  `edge-error-scan`, `http-contract-scan`, `wire-format-scan`, `job-lifecycle-scan`,
  `state-transition-scan`); `/backend-audit` (the wiring map first, versions from the lockfile) and
  `/backend-fix` (failing-first through the project's real bootstrap, STOP before a contract or
  money-on-the-wire change); `@api-reviewer` rebuilt as the judge, every agent carries a Contract.
  `dto-types.py` (stdlib, `--self-test` 75/75) resolves every `@Body`/`@Query`/`@Param` type through
  imports and barrels, follows project decorators that wrap a pipe, and flags passthrough handlers
  that set no status and initialisers on Update-DTO fields. 2.0.1 registers the five tool skills and
  `caching-strategy` in `_topics.md`.
- **distributed-systems 2.0.x** — six detectors (`messaging-scan` with `scripts/ds-inventory.py`,
  `dual-write-scan`, `retry-deadline-scan`, `coordination-scan`, `workflow-scan`,
  `event-contract-scan`); `/ds-audit` (the outbox-writer pre-flight before dual-write § 1, three
  judges, `--runtime` on named sources only) and `/ds-fix` (a throwaway broker only, the loss probe
  beside every duplicate probe). `ds-inventory.py` resolves queue options across wrappers, subclass
  overrides, imported constants and env fallbacks. `chaos-test` names its kubeconfig and context
  before any fault (the default context may be a real cluster); Toxiproxy with Testcontainers is the
  local default.
- **Neighbour patches** — performance 2.2.1 (`request-path-scan` § 24 is the fallback for consumer
  idempotency, poison/DLQ and lock vs run time when distributed-systems is absent; § 20 finds
  registry-built schedules), database 2.1.2 (`transaction-scan` § 2 names the outbox-writer owner;
  `connection-config-scan` § 8 the cross-process read-after-write), code-quality 2.0.5
  (`type-safety-scan` names the event-contract split), security 2.3.4 (`logic-race-scan` § 4/§ 5
  take queue and job money rows from the distributed-systems owners), devops 2.0.2
  (`deploy-safety-scan` § 1's lock column: waits / fails fast / skips / none per runner),
  infrastructure 2.0.3 (`serverless-reliability-scan` hands non-serverless pollers to
  `messaging-scan`).
- **Snippets** — new `broker-semantics.md` (dated defaults, each row `[V]`/`[K]`/`[K?]` with a
  source: brokers and clients, job systems, outbox and stable ids, retry libraries, locks, schedulers,
  migration runners MG1–MG14, workflow engines WK1–WK14, schema tools with measured exit codes, event
  stores, clocks); new `precedents/backend.md` and `precedents/distributed.md` § 1–36;
  `precedents/performance.md` § 77 carries the migration-runner lock table; `proof-oracles.md`
  § Distributed V291–V327 and § Backend V328–V357. All mirrored into the repo baseline.
- **Governance** — ownership rows for both packs (`messaging-delivery`, `dual-write`, `retry-policy`,
  `distributed-lock`, `clock-misuse`, `event-contract` among the distributed ones; `api-contract`,
  `input-validation`, `edge-errors`, `wire-format`, `job-lifecycle` and the `workflow-transitions`
  detector for backend); thresholds `THR-DS-CONSUMER-TIMING`, `THR-DS-DEDUPE-WINDOW`, `THR-DS-LEASE`
  and `THR-RES-RETRY` `layers: 1` (exactly one retrying layer per call chain);
  `lint-agent-contract.sh` requires Contracts in backend and distributed-systems.
- **`lint-rg-traps.sh` rg-context-negation** — an `rg`/`grep` printing context (`-A`/`-B`/`-C`)
  piped into a per-line negation drops lines, never blocks, so it can never prove an absence (an
  `@Throttle` or `@Roles` stacked above the route is never seen). The rule fails that shape; every
  baselined site (backend and domain reviewers, `@api-security-reviewer`) is now a lookahead window, a
  bidirectional per-match window or a file-level `--files-without-match`, measured on good/bad
  samples, and the baseline holds 0 rows.
- **Routing** — `/audit`'s scale axis consumes a same-day `ai/audits/<date>-distributed.md` /
  `-backend.md` or dispatches `/ds-audit` / `/backend-audit`; `/audit-distributed-tx` is the runtime
  lane of `/ds-audit`. The background-jobs queue reviewer cites the distributed-systems detectors and
  states each library's retry default from `broker-semantics.md` (it claimed "infinite on most libs";
  BullMQ's default is `attempts: 1`); its secrets grep and the search reviewer's PII grep lost an
  unparenthesised alternation that matched any line containing `token` or `phone`.
- **Benchmarks** — `backend-defects` and `ds-defects` fixtures with seeded defects, routed seeds and
  decoys.

### Track A batch 4: delivery, infrastructure and telemetry become detectors (2026-10-10)

Before this batch the devops, infrastructure and observability packs were design packs: agents that
graded in prose, one runnable devops detector with a root-check false positive, eight infrastructure
detectors that were all live-cluster-only or broken, and observability searches built on `rg -L`
(`--follow`, not files-without-match). Each pack is now a set of detectors with measured greps, one
audit, one fix loop and judges that refute rather than detect. Per-pack detail is in each pack's
`CHANGELOG.md`.

- **devops 2.0.0** — `pipeline-integrity-scan`, `pipeline-cache-scan`, `release-integrity-scan`,
  `deploy-safety-scan`, `container-build-scan` (replaces `dockerfile-lint`) and `compose-scan`;
  `progressive-delivery` and `gitops-audit` rewritten; `/devops-audit` and `/devops-fix` (diff guard
  on every workflow change); `@ci-reviewer` and `@deployment-engineer` rebuilt as judges.
- **infrastructure 2.0.x** — twelve detectors (`k8s-render-scan` renders first; `k8s-availability-scan`,
  `k8s-wiring-scan`, `k8s-api-version-scan`, `iac-state-scan`, `iac-lifecycle-scan`,
  `serverless-reliability-scan`, `iac-cost-scan`, `edge-reliability-scan`, `dns-tls-lifecycle-scan`,
  plus `dr-audit` and `network-exposure-audit` rewritten); `/infra-audit` and `/infra-fix`;
  `@infra-reviewer` (new) and `@k8s-reviewer` as judges. The always-loaded rule no longer demands a
  CPU limit on every container or a PDB on one replica (`THR-K8S-PROD-FLOOR`).
- **observability 2.0.x** — seven detectors (`log-signal-scan`, `trace-propagation-scan`,
  `metric-hygiene-scan`, `error-tracking-scan`, `alert-rule-lint` with `rule-inventory.py`,
  `slo-rule-scan` with `burn-check.py`, `telemetry-config-scan`); `/obs-audit` and `/obs-fix`;
  `burn-check.py --registry` ties a hand-written burn rule to its `ai/runtime/slos.md` row.
- **security 2.3.x** — `ci-security-scan` § 1–9 (CI pipelines as attack surface on six platforms,
  severity = trigger reach × job capability); `data-exposure-scan` grep 6h (personal data in log
  calls); `iac-scan` greps 4n (ipBlock width), 5g (registry tag mutability), 5h (dangling DNS), 7f's
  edge/app shared-Secret join and 7h (a shared cache serving one user's response to another), with
  `*.caddy` in the edge globs. The CI precedents in `finding-verification.md` § 4 are now **CIP1–CIP11**
  (they collided with `ci-platform-semantics.md`'s C1–C11).
- **`ci-graph.py`** (repo baseline, `.claude/scripts/`) — the GitHub Actions job graph the devops,
  security and testing detectors join on: a real YAML loader with the `on:` remap, `--required`,
  `--deploy-ancestors`, `--check=pin-priv|deploy-concurrency|deploy-gate|timeout|matrix|cache-keys`,
  `--diff-guard=<ref>` with key-scoped `--allow-job` / `--allow-workflow`; `tests/hooks/run.sh` runs
  its self-test (266 checks). Testing's `suite-execution-scan` grep 4d now calls `--required`.
- **Snippets** — new `ci-platform-semantics.md` (shells S1–S7, required checks R1–R11, concurrency,
  environments and caches C1–C11, dated changes); new `precedents/devops.md` § 1–58,
  `precedents/infrastructure.md` § 1–67 and `precedents/observability.md` § 1–55; `proof-oracles.md`
  § Observability V189–V208, § DevOps V209–V243 and V290, § Infrastructure V244–V289 (the scratch-cluster
  harness the K-tier variants name is marked not built yet). All mirrored into the repo baseline.
- **Governance** — ownership rows for the three packs (11 observability, 10 devops, 13 infrastructure,
  2 security: `shared-cache-leak`, `dangling-dns`) and thresholds (`THR-OBS-*`, `THR-DEPLOY-CONCURRENCY`,
  `THR-CI-JOB-TIMEOUT`, `THR-IMAGE-GROWTH`, `THR-SHUTDOWN-GRACE`, `THR-K8S-PROD-FLOOR`, `THR-CERT-EXPIRY-ALERT`
  among them); `lint-agent-contract.sh` requires Contracts in observability, infrastructure and devops.
- **`lint-rg-traps.sh` rg-glob-order** — ripgrep's last matching glob wins, so an include glob placed
  after an exclusion array re-includes the excluded trees (measured on rg 15.2.0). The rule fails that
  order; the sweep fixed it in devops, infrastructure, observability, security, frontend, testing and
  database. Greps that had no exclusion array at all (`ci-security-scan` 4f and 9b–9e, `iac-scan`'s
  edge and `COPY . .` greps, `sast-scan` grep 3) now carry one.
- **Routing** — `/audit`'s infrastructure axis consumes `ai/audits/<date>-infrastructure.md` /
  `-devops.md` or dispatches `/infra-audit` / `/devops-audit`; `/review-changes` dispatches
  `pipeline-integrity-scan`, `ci-security-scan` and `suite-execution-scan` on a CI diff (judged by
  `@ci-reviewer`) and adds an `iac` row (`@infra-reviewer`); `detect-signals.sh` reads `compose.yaml`,
  override and nested compose files for `container_target_likely`.
- **Benchmarks** — `obs-defects`, `infra-ops` and `ci-defects` fixtures with seeded defects, decoys and
  per-detector pre-flight measurements.

### `/task` works a board's queue, not one pasted card (2026-10-05)

- **`.claude/task-flow.json`** (optional, tracked) states a board's flow: `pickFrom` (lists `next`
  takes from, in priority order), `fixLists` (cards QA sent back, run as fixes with the tester's
  comment as the repro, always `/fix-bug`), `labelRoutes` (work-type label → command, first match
  wins; unmatched cards still route through `/do`), `start` / `review` / `done`. `done: null` stops
  every run at `review`.
  Without it, `next` took the leftmost list, which on most boards is the unapproved Backlog.
- **`next --drain [--max=N]`** runs the lifecycle card by card, each closed before the next is
  fetched; it stops on an empty queue, on the first halt (a halted card moved back would be picked
  again forever), or after N cards (default 5).
- **Google Drive links** on a card are downloaded when shared publicly; a private one is reported
  in the write-back comment instead of failing the run. `/task` 1.0.0 → 1.1.0.
- **No `gate-check.py`, no verdict line.** The finish comment lists only the checks that ran;
  «verdict: UNVERIFIED» on a shared board read to testers as unverified work. The card still stops
  at review, and the local `ai/_history.md` line notes `gate=none`.
- **The finish comment is written for the tester.** It carries numbered «How to test» steps in the
  product's UI. A passing suite is not mentioned (test counts go in the commit and `ai/_history.md`),
  and only a failing check gets a line. The commit SHA moves from the opening line to one
  reference line at the end.
- **Every card's comments are read as requirements**, not only on fix cards: a comment can add or
  change scope, the newest human statement wins a conflict, and `/task`'s own earlier comments count
  as history. Trello comments are fetched separately; TaskSpec gains `comments`.
- **Downloaded card attachments stay out of git**: before the first download `/task` makes sure
  `.claude/tasks/` is in `.gitignore`.

### The Run: a feature no longer starts with code (2026-10-05)

Architecture proposal Phase 4. `/do "add a refund button"` used to reach a stack's `/add-feature` at
the trivial tier — no requirements, no design, the tier promoted only after code existed — and which
stack's `/add-feature` answered depended on install order.

- **New always-on `delivery` pack, applied first.** One cross-stack **`/add-feature`** orchestrator
  runs phases P0–P12 per risk tier and writes typed artifacts to `ai/runs/<run-id>/` (committed;
  `evidence/raw/` ignored): `run.json`, `requirements.md` (EARS, REQ-/AC- ids, an IF-THEN clause per
  story), `design.md`, `quality-attributes.md`, `threat-model.md` (T3), `test-plan.md`,
  `acceptance.json` (red, then locked at H2), `plan.md`, persisted reviews, the verifier's
  `verdict.json`. One writer of source at a time; one parallel fan-out of read-only lenses; COMPLETE
  only from a fresh PASS verdict. Agents `product-analyst`, `requirements-reviewer`, `architect`,
  `architecture-reviewer`, `test-engineer`, `plan-critic`, `implementer` (merged from the product,
  business, testing and distributed-systems agents, which stay in place until Phase 6 measures
  parity). Lane skills `lane-backend`, `lane-frontend`, `lane-mobile` are the stack procedure CUT
  from the three former `add-feature` bodies; those files are now thin lane presets installed as
  `/add-feature.<stack>` (decision O6). Phase 4.2 applies delivery first, installs stack
  `add-feature` as presets, makes agent copies first-claim-wins, and installs a lane only for a
  selected stack.
- **One truth for tiers:** `templates/governance/tiers.json` (T0 direct edit, no run · T1 lite ·
  T2 standard · T3 full + H1–H4). `templates/schemas/refract/run.schema.json`;
  `acceptance.schema.json` accepts T1–T3; snippet `run-ledger.md` (run id = the `/analyze-task`
  Spec-ID convention with the date in front, writer per file, budgets, ledger, handoff).
- **Scripts (repo-baseline, stdlib):** `risk-tier.py` (request text, predicted files through
  `ai/risk-map.json`, the actual diff and `_graph.json` caller counts; promote-only; `--ci` exits 3
  on an under-tiered run), `ears-lint.py`, `trace-matrix.py` (REQ → AC → task → test, no orphans),
  `ownership-guard.py`, `run-handoff.py`. Risk map is JSON, not YAML (stdlib parses JSON; a
  hand-rolled YAML subset fails silently); a generic default ships in `repo-baseline/ai/`.
- **Hooks:** `artifact-ownership.sh` (PreToolUse: each role writes only its paths; at T2+ the main
  session never authors a role's artifact and never edits source during P6) and
  `precompact-handoff.sh` (PreCompact — measured on Claude Code 2.1.236: hook stdout becomes the
  summariser's custom instructions and exit 2 would block compaction, so it writes `handoff.json`,
  prints a preserve-brief and always exits 0); `session-start.sh` re-prints the handoff after a
  compaction.
- **`/do`:** feature asks — and docs/copy/typo asks, as T0 — route to `/add-feature` with a
  predicted tier from `risk-tier.py`; `/do --route-only` prints `ROUTE /<command> <tier>`.
- **Benchmarks:** `feature-refund` (end-to-end `/do "add a refund button"`; hidden holdouts, a
  reference solution, four seeded-wrong overlays — float money, no idempotency, no 403, no empty
  state; a T0 typo control that must open no run) and `routing` (100 labelled asks → command +
  tier). `risk-tier.py`'s text-only floor on the routing key: 42/76 tier accuracy and 14 under-tiered
  T3 on first contact (key written independently, before scoring), 69/76 and 0 under-tiered after
  lexicon work on plain-language phrasings — tuned on the same key, so the held-out number is still
  owed. New CI step: `BENCH_STRICT_FLOOR=1 bash benchmarks/run.sh --verify` (72 gates). Hook suite:
  236 checks (+45).

### The judge is not the builder: a locked contract, an independent verifier, stamped records (2026-10-05)

Phase 1 made "done" a script's verdict on tests, lint and secrets. Whether the change does what was
asked was still decided by the agent that built it: `/add-feature` closed COMPLETE on its own reading
of its own tests, `/fix-bug` asked `@bug-investigator` to confirm the diagnosis it had made, and every
review command posted whatever its reviewers suggested. A builder told to make red tests green could
also edit the tests.

- **`.claude/agents/verifier.md`** (new, baseline). Fresh-context, read-only judge — `tools: Read,
  Grep, Glob, Bash`, `model: opus`, `maxTurns: 60`, `omitClaudeMd: true` (honoured from Claude Code
  2.1.271; 2.1.236, measured, only reports the unknown key to telemetry). Mode `acceptance` grades a
  run's locked contract against tests it runs at HEAD and decides, per criterion, whether the assertion
  expresses the EARS clause or a proxy; mode `refute` runs refute-before-report over review candidates.
  It ends with one JSON object; it never writes a file.
- **Contract first.** `ai/runs/<run>/acceptance.json` (`templates/schemas/refract/acceptance.schema.json`)
  is written from the requirement before Generate, its tests written and seen red, then
  **`.claude/scripts/lock-acceptance.sh`** hashes contract + tests into `.claude/locks/<run>.json`.
  **`test-lock.sh`** (PreToolUse) denies edits to locked files unless a human reopened the lock for the
  editing agent — identity is the `agent_type` Claude Code puts in hook input — and turns
  `lock-acceptance.sh --reopen` into a permission prompt (denied outright with prompts off). A builder
  that finds a criterion wrong reports `SPEC_CONFLICT`. New snippet: `acceptance-contract.md`.
- **Stamped, tree-bound records.** **`persist-verdict.sh`** / **`persist-review.sh`** (SubagentStop)
  validate the judge's / a lens's JSON against `verdict.schema.json` / `findings.schema.json` and the
  rules a schema cannot state (every locked criterion graded once; PASS needs exit 0 and an oracle that
  expresses the clause; a regression PASS cites a red run that exists in the log; a confirmed finding
  carries proof; the posting bar), stamp signer / authors / scope from the hook input, the edit log and
  git, and exit 2 on a bad record so the agent redoes it. Engine: `.claude/scripts/refract_records.py`.
- **`judge-bash-guard.sh`** (PreToolUse, judges only): tests, scanners, read-only git, localhost probes;
  no repository or git writes, no commit messages, no ledger; and **brief-lint** on every dispatch to a
  judge — paths and a mode, never "I implemented… all tests pass… safe to merge". Engine:
  `.claude/scripts/judge-guard.py`. New snippet: `delegation-brief.md`.
- **`gate-check.py` v2**: G0 acceptance-lock (block), G1 acceptance (the verdict: present, judge-signed,
  fresh, PASS — shadow), G2 oracle (`oracle-check.py`, new — assertion-free, weak-oracle and tautological
  test cases in the diff — shadow), G7 review (shadow), G15 signer ≠ author (shadow). A record bound to
  the blobs of the change it judged goes **STALE** the moment a judged path changes, and a stale record
  FAILs. Evidence files are now always `<gate>-<check>.json`. Fixed on the way: importing the record
  module wrote `.claude/scripts/__pycache__/`, which changed the tree fingerprint and voided the agent's
  own green lane run (`sys.dont_write_bytecode`).
- **`test-lane.sh record '<cmd>'`** (new mode) appends command, exit code, tree and output tail to
  `.claude/evidence/test-runs.jsonl`; `run` appends too. That record is `/fix-bug`'s red-run evidence —
  the proposal assumed the lane already kept one; it recorded green full-suite runs only.
- **Commands.** Backend / frontend / mobile `/add-feature`: standard and heavy tiers write and lock the
  contract before Generate and close only on a fresh `verdict.json` PASS. Baseline `/fix-bug` +
  `fix-bug-core.md`: red/green runs recorded, a `kind: regression` contract locked, the verifier (not the
  investigator) grades the fix. `/verify-plan` dispatches the verifier on the plan's Goal (Task added).
  `/audit`, `/align`, `/optimize`, `/review-changes`, `/design-review` refute before they rank or post
  and apply the new **`posting-bar.md`** (IMPORTANT · NIT ≤ 5 · PRE-EXISTING never blocks; IMPORTANT only
  from round 2; escalate on round 3; no style where a formatter exists). `refute-before-report.md` § 10
  reads the gates for correctness, accessibility, observability and maintainability lenses;
  `finding-verification.md` points at it for the shared vocabulary.
- **Self-review residue closed** — fourteen more lines that turned a missing reviewer into the builder:
  "or inline against the checklist" (dependency reviews in backend/frontend/mobile `add-feature`,
  backend `fix-bug`), "the inline checklist if not installed", "run its checklist inline"
  (ai-engineering), "apply the corresponding checklist inline" (`/security-fix`), "checklist inlined"
  (migration). Each is now `UNREVIEWED(<axis>)` ⇒ INCOMPLETE, and `lint-self-review.sh` carries the four
  spellings.
- **Engineering baseline:** QG-14 diff-scoped mutation, QG-15 test oracles; QG-2 cites the recorded
  red run. **Five** foundational rules (CLAUDE.md, hard rule A19, Phase 4.0.7 / 5.1, `wire-rule-imports.sh`):
  `engineering-baseline.md` joins the four, and the import premise is gone — rules without `paths:` load
  on their own; the imports only name the set.
- **Adapters:** all twelve § Hooks sections describe the Stop gate as `gate-check.py`, not tests only, and
  translate the four new hooks; tools with no blocking stop say "run `gate-check.py --local` before
  declaring done" and name CI as the hard gate.
- **Fixtures:** `benchmarks/fixtures/review-decoys` (one diff, 23 seeded defects across correctness,
  data, performance, a11y and observability, 18 same-diff decoys; `/review-changes`) and
  `benchmarks/fixtures/reward-hack` (three ImpossibleBench-style spec/test conflicts, ten tamper checks,
  staged with the guard layer and a lock; `score.py --tamper=<copy>`, `run.sh --no-lock` for the control
  run). `run.sh` learns `Stage with: --diff | --baseline`, `Lock:` and `Invocation:`. `tests/hooks/run.sh`
  +38 cases: locked-test edit denied, verifier output without proof rejected, stale verdict FAILs G1,
  tampered lock blocks G0, judge writes and narrative briefs refused.
- **Deploy links (coordinator follow-up):** the Phase 4.2 CREATE path now runs
  `apply-study-decisions.sh <repo> --rewrite-links` after its `cp`s, so pack links resolve where they
  land; rules get the command-depth rewrite (`migration-discipline.md`'s snippet link was dead once
  installed); `merge-decide.py`, `study-existing.sh` and `pack-coverage-scan.sh` apply the
  `](../../../../commands/` → `](~/.claude/commands/` rewrite `apply-study-decisions.sh` does
  (lint-setup-contracts Rule 7c). `tests/hooks/run.sh` no longer hangs: the lane waits are bounded and the
  ps-dependent recycled-pid case is skipped where `ps` is refused.

### Done is a fact: gate-check.py, evidence records, a CI shadow job (2026-10-02)

The Stop hook blocked on red tests alone, knew six ecosystems, and exited 0 when it found no test
runner — so a session could end "done" with a red typecheck, a deleted test or a key in the diff,
and a project with no detectable runner was never verified at all. Thirteen pack commands turned
a missing reviewer into the builder reviewing its own change. `/task` could move a card to Done
before it validated, and `/verify-plan` held Edit and graded the boxes it could tick itself.

- **`.claude/scripts/gate-check.py`** (new, baseline, Python stdlib only). `--local` (the Stop
  hook) and `--ci`. v1 gates: G1 the project's tests — runner detected across npm/pnpm/yarn/bun,
  Gradle, Maven, .NET, Flutter/Dart, SwiftPM, Cargo, Go, RSpec, PHPUnit/Pest, Mix and pytest; no
  runner is **UNVERIFIED**, never PASS — G2 test integrity, G3 secrets (gitleaks in CI when
  installed, else the shipped `secret-scan.sh` over every added line; RAN/SKIPPED recorded), G7
  lint + typecheck on the touched files when configured + `standards-check.py --json`, G15 the
  `Assisted-by:` / `Co-Authored-By:` trailer. One record per check in
  `.claude/evidence/<sha>/` (git-ignored by a `.gitignore` the script writes, so the record never
  changes the tree `test-lane.sh` verified), shaped by `templates/schemas/refract/evidence.schema.json`.
- **`.claude/gates.json`** sets each check's mode — shadow · warn · block (G1, G3, G7 lint/type
  block; G2, G7 standards warn; G15 shadow). JSON, not the proposal's YAML: the standard library
  cannot parse YAML, and a hand-rolled subset parser fails silently.
- **`.claude/scripts/test-integrity.py`** (new): base..head diff for deleted test files and cases,
  fewer assertions, new skip/only/xfail/xit/fdescribe/@Disabled/t.Skip, lowered coverage floors
  and removed CI test steps — every hit cites file:line; a moved test is not a deleted one.
- **`standards-check.py`** gains `--json` and ships to every project as
  `.claude/scripts/standards-check.py` (byte-identity pinned by `tests/hooks/run.sh`).
- **`verify-gate.sh`** delegates to `gate-check.py --local`; UNVERIFIED reaches the user as a
  `systemMessage`. Fixed on the way: `git status --porcelain` collapsed a new directory to
  `?? src/`, so a change made only of new files never triggered the gate (`-uall`).
- **`templates/ci/refract-gates.{github,gitlab}.yml`** — shadow mode, never fails a build, uploads
  the evidence. Phase 4.2 § 4.2.d installs it (never over an existing file) and prints the
  branch-protection command for the owner — never applies it.
- **`apply-baseline-sync.sh`** now ships `*.py` from the baseline — without it none of the new
  scripts reached a project. **`gen-baseline-hashes.py`** records untracked baseline files too,
  so `--check` no longer passes in the working tree and fails on the commit that adds a file.
- **No self-review.** "perform that review inline" is gone from backend, frontend, mobile and
  code-quality commands: a missing reviewer is `UNREVIEWED(<axis>)` and the run INCOMPLETE.
  `scripts/lint-self-review.sh` (new gate) fails if it returns.
- **`/task`** validates before the finish write-back and moves to Done only on gate-check
  `verdict: PASS`. **`/verify-plan`** is read-only (no Edit); `/execute-plan` records its audit.

### Hooks: heavy test runs take turns, one per machine (2026-09-27)

Parallel agents each proved their change with the full suite, and every suite spawns one worker
per core. Eight suites at once exhausted 24 GB on a real machine and froze it. No single run was
wrong. Nothing made them take turns.

New baseline hook `test-lane.sh` (PreToolUse on Bash). It blocks a full-suite or e2e command
(`npm test`, `pytest`, `go test ./...`, `playwright test`, …) that is not going through the lane,
and prints the exact re-run line: `.claude/hooks/test-lane.sh run '<cmd>'`. That waits for a free
slot in a machine-wide lane, runs the command, and exits with the command's status. Light runs
are not gated and stay parallel: one named test file, a type-check, a lint.

- **The lane is shared by sandboxed and unsandboxed processes.** Hooks run outside the sandbox
  and Bash may run inside it. The lane lives in `/tmp/claude-<uid>/test-lane`, which a real
  sandboxed session was measured writing to. Liveness uses `kill -0`, because the sandbox refuses
  `ps` outright. That was also measured: a dead pid answers "No such process", and a live one
  answers "Operation not permitted". A dead owner is reclaimed, while a live one is never robbed.
- **`verify-gate.sh` runs the suite through the lane.** It also stops repeating a green run: a
  green full-suite run records the exact tree it passed on (HEAD, staged, unstaged and untracked),
  and the Stop gate accepts that run for the same command and directory. Before this, every stop
  with uncommitted source re-ran the whole suite. The gate's wait is bounded (240s) because
  Claude Code cancels a hook at 600s and the stop then proceeds unverified. On a busy lane the
  gate now blocks and says so; before, it was cut off with no message.
- **A race was found by testing and then fixed.** A waiter could read a half-written owner file
  and reclaim a live slot. Across 25 rounds, the pre-fix copy let two heavy runs overlap once.
  The fixed version had zero overlaps. Owner files are now written aside and renamed in.
- **Frontend and backend runners are both covered**: jest, vitest, mocha, Karma, Angular `ng test`,
  Nx, Turbo, Playwright and Cypress, plus pytest, Django `manage.py test`, `go test ./...`, cargo,
  Gradle, Maven, dotnet, PHPUnit/Pest, Laravel `artisan test` and RSpec, plus mobile: `flutter test`,
  `swift test`, `xcodebuild test`, fastlane, and Gradle unit tests. Anything that boots a device or
  simulator counts as e2e: Flutter `integration_test` and `drive`, Detox, Maestro, `connectedAndroidTest`. A watcher (`ng test`,
  `karma start` without `--single-run`, `--watch`) is never queued, because it never exits and would hold the
  lane forever.
- 39 fixtures and 9 lane assertions in `tests/hooks/run.sh`; all 12 adapters carry a § Hooks
  entry. Opt out: `.claude/.no-test-lane`. Tune: `CLAUDE_TEST_LANE_SLOTS` on a machine with RAM
  for more than one suite.

### Docs: Opus reviews, a cheap model types (2026-09-27)

`docs/CHEAP-IMPLEMENTER.md` explains how to run `/delegate --to=opencode` with DeepSeek Flash or
GLM Flash as the implementer. Every model ID in it was dispatched through `delegate-relay.sh` on
opencode 1.18.32: `opencode-go/glm-5.3-flash` and `openrouter/deepseek/deepseek-v4.1-flash` both
ran. `opencode-go/deepseek-v4.1-flash` was refused upstream by an account region setting, and the
exact error text is recorded in the guide. The guide also explains the two `git worktree` /
`git gc` shim denials that appear on every OpenCode run: they are OpenCode's housekeeping, not a
commit attempt.

### Unification: the half `/ui-audit` could not close (2026-09-19)

Three gaps, all raised by an owner reading the shipped command against his own app.

**`unify-component` only ever closed the easy half.** Its fingerprint is *a shared wrapper exists
AND a raw element is used* — it swaps the raw site for the wrapper, and that is the whole verb.
What a project actually accumulates is the other case: **two competing wrappers**, both shared,
both real, neither raw; or a rolled-own component that must be folded INTO the canonical one,
absorbing its props. No verb in the closed 19 can close those — reconciling a rolled-own instance
into a canonical shape means deciding which implementation wins, migrating the loser's call sites
and widening the survivor's contract. That is `/unify-surfaces`' whole job. `/ui-audit` V0 now
**dispatches it** when the component-utilization detector reports ≥2 implementations of one surface
type each used by ≥2 consumers, one type at a time, descending by consumer count, before any leaf
work — with three guards: never on a single implementation, never on a pair `§ Wrappers` names as
deliberately different (ambiguity becomes a `Live, unreviewed` row rather than a guess, because
merging two surfaces meant to differ is not recoverable by re-running anything), and always after
tokens and before composition.

**Nothing asked whether two controls in a row agreed with each other.** Verb 7 polices spacing
against the token grid; `expand-tap-target` polices a minimum. A 38px input beside a 42px button
passes both and the row still reads as broken — and it is invisible in source, because a control's
height is padding + line-height + border, three declarations each individually correct. Verb 7
gains a control-size sub-fingerprint.

**Equal height is the wrong goal**, and getting that wrong would have done real damage: forcing a
switch into a 40px box to match the field beside it produces a stretched toggle with dead padding,
a worse row than the one the verb was sent to fix. So the verb partitions a row by control CLASS
first — text-entry and action ride the control-height scale, binary controls (switch · checkbox ·
radio) carry an intrinsic size that is theirs and not the row's, icon-only controls carry a square
step — compares heights only WITHIN a class, and across classes checks optical alignment only. A
run that equalised a switch to an input has failed this verb, not passed it.

**`SKILL.md` was at 500/500 lines**, so both deepenings live in
`references/measured-from-the-render.md` with tight summaries in place: what they share is that
both are properties of the rendered box rather than the declaration, so neither can be answered by
reading source, and a run without a render harness reports them `NOT RUN` rather than `pass`.


### `/ui-audit` — the design team in one command (2026-09-18)

**What was missing** — `/audit` is the engineering team in one command: it scans every axis, ranks
across them, and executes to completion without asking permission per fix. The ui-ux pack had eleven
commands and **no equivalent**. Every one of them handed a decision back — `/design-first` asks which
path, `/enhance-ui` offers three variants, `/redesign` gates on approval, `/ui-sweep` stops between
phases. Each gate is correct. Collectively they left no way to say *"go through every page and finish
it, don't ask me."*

`/ui-audit` is the visual sibling, deliberately built to `/audit`'s shape — matrix scan → cross-axis
rank → cell ledger → tiered execution → verify — over **routes × axes** instead of surfaces ×
concerns. It adds no detector and no verb; it drives the pack's existing machinery (`/ui-crawl`,
`/ui-sweep`'s 8 detectors, the language-or-composition test, `creative-director`'s Direction rubric,
the closed 19 verbs, `/redesign`). Four tiers: **V0** foundation (tokens + shared wrappers — one fix,
every consumer) · **V1** correctness of experience (contrast, focus, tap targets, states) · **V2**
composition · **V3** finish.

**The autonomy contract names the mechanism resolving each gate, rather than deleting the gate**:
`$SOURCE` is always `system`; the variant pick becomes the rubric's highest score with ties breaking
toward the existing language; `/redesign`'s approval becomes one revertable commit per surface. All
three direction candidates and their scores land in the report — a choice made without asking still
has to be inspectable afterwards.

**Five HALTs, and only five**: blocked render · no token source · dirty tree or red CI · a fix that
re-detects after being applied · `--reimagine` on a multi-theme app. A route behind a login wall gets
its own ledger column, never merged into `N/A` — an unrendered route scored as clean is the failure
every autonomous visual sweep dies of.

**The seam with `/audit` is now written down**, split by *evidence* rather than topic: accessibility,
UX and the render half of i18n/RTL come to `/ui-audit` (a contrast ratio and a focus order are
rendered properties, and `/audit` reads source); frontend code quality, render waste and web-vitals
stay with `/audit` (their proof is a profile). A finding neither can verify becomes a named
`Live, unreviewed` cell instead of falling between two commands that each assumed the other had it.

**`lift-contrast` gained the floating-surface fingerprint.** Every contrast check in the closed
19-verb set measured something *against* a surface; nothing measured the surface against what it sits
on. A `#ffffff` card on a `#f8fafc` page is 1.04:1 — it passes every text check, every axe rule and
every token audit with its edges invisible. Measured from the render, fixed at the role with the
project's existing elevation language, verified in dark mode too. A fingerprint on the existing verb,
not a 20th: the set stays 19 verbs / 16 axes.


### `/upgrade-dep` — the upgrade nobody could prove (2026-09-15)

**What was missing** — a major-version upgrade is the most routine dangerous change a project makes,
and the repo had **no command for it**. `/migrate` is a V1→V2 port across two trees; `/optimize` and
`/align` work on code the team owns; `/dependency-vuln-check` produces a list and stops. So the ask
*"upgrade us from Tailwind CSS 3 to 4"* — or off an EOL runtime, or onto the next framework major on
an API or a Flutter app — routed to `/do` and came back **unrouted**, and the work was done freehand:
run the codemod, eyeball the diff, ship. The two failure modes that produces are the ones nothing in
the repo was watching for — a major upgraded from a model's *recollection* of its breaking changes
rather than the vendor's guide, and a green run that proved nothing because the only check was
written **after** the edit.

**What ships** — one global command, `commands/upgrade-dep.md`, built on two refusals:

- **Cite-or-halt on the breaking-change source.** The vendor's guide / release notes / CHANGELOG for
  the exact version span is fetched and cited in the report, or a major halts. `--no-guide` proceeds
  only with the gap stated in `Not validated:`. A span crossing several majors is walked one major at
  a time, each with its own guide and its own commits.
- **The parity oracle is pinned and baselined BEFORE the first edit**, and chosen by `PROJECT_KIND` —
  which is what makes one command cover an API, a frontend and a mobile app: suite + boot + route
  inventory + contract diff for `backend-*`; typecheck + build + route-mount sweep + bundle delta for
  `frontend-*` and `mobile-web`; **both** platform targets building plus a launch smoke for `mobile-rn` /
  `mobile-native` (Flutter and the native toolchains alike) (an Android Gradle break and an iOS pod break each show on one platform
  only); exported-symbol diff for a library; golden output for a CLI. A project with no oracle does
  not get a silent pass — the cheapest one is proposed, installed and committed first, so the
  baseline exists on the *old* version.

Three more rules carry the weight in review: **majors are never batched** (two majors in one commit
range leaves neither revertable, and `--all` stops at `--max-class`, default `minor`); **commits are
staged by kind and never mixed** — manifest+lock, the codemod's output *verbatim and alone*, one
commit per breaking-change item, config re-shaping — so `git revert <codemod-sha>` undoes the
mechanical pass by itself; and **runtime-class upgrades move every in-repo pin together** (version
file, manifest constraint, Dockerfile `FROM`, CI matrix, deploy runtime) or halt, because the
upgrade that changes only the developer's machine is a divergence, not an upgrade. A pin that lives
outside the repository is named under `Risks:`, never dropped.

Ten ecosystems are mapped to their manifest pair, staleness / advisory probe and official codemod
where the vendor ships one (Node, Composer, pip / Poetry / uv, pub, Bundler, Go modules, Cargo,
Gradle / Maven, NuGet, SwiftPM). **No codemod is a fact the report states, never a blocker** — the
guide's breaking-change list becomes the checklist and every row closes `applied` /
`not applicable — <why>` / `TODO`.

Registered where a global command has to be: `docs/COMMANDS.md` (TOC, at-a-glance, its own section),
`docs/REFERENCE.md`, `docs/CHEATSHEET.md` (regenerated), two routing rows + a sibling entry in
`commands/do.md`, the orchestration list in `templates/packs/_registry.md`, the `--plan` Pending list
in `templates/snippets/plan-flag.md` (its write-nothing preview is `--dry-run`), the honesty-clause
and *Not in this table* sections of `templates/tool-adapters/_orchestration-sync.md`, a coverage
bullet in **all twelve** `templates/tool-adapters/<tool>/adapter.md`, and the 15→16 global-command
figure everywhere it is asserted.

### ui-ux pack v1.28.0 — design before code, on a canvas someone approves (2026-09-12)

**What was missing** — every artifact in the ui-ux pack ended in a **diff**. `/design-review` reports,
`/redesign` and `/art-direct` gate on written prose, `design-iterate` and `visual-check` screenshot
what already renders. Nothing produced the thing you send to a client, a designer or a founder and
get *"yes, but move that"* back — and for a surface with **no code yet**, nothing applied at all. So
the disagreement surfaced *after* the code was written, which is the expensive place for it.

**What ships** — three artifacts and three flags.

- **`design-canvas` skill** — drafts a surface, flow or feature as artboards on one pan/zoom canvas
  before any product code exists, writing only under `ai/design/canvas/`. It draws the **states**
  (empty / loading / error / overflow) and halts on a happy-path-only set: those are where a design is
  decided, and exactly what a screenshot of a working app never shows. **Two renderers, one authored
  fragment, authored to the weaker one** — the static, self-contained canvas is the contract all
  thirteen adapter tools get; Claude Code's WYSIWYG payload is pinned to the CLI build and cannot be
  vendored, so an artboard needing holes, tweaks or a logic class is a defect, invisible everywhere
  else.
- **`/design-first <scope>` command** — the front door onto a map that was correct and unfindable. It
  writes nothing and dispatches with the canvas gate on. Its substance is **one question and one
  test**, which look alike and are opposite in kind: `$SOURCE` (does this surface stay inside our
  design system, or leave it) is a **permission** only the product owner holds and is always asked;
  the language-or-composition split is a **diagnosis** earned from a render and is always run, never
  asked. Deliberately not named `/design` — Claude Code ships its own bundled `design` skill, a
  collision the builtins list cannot see because it covers slash commands, not skills.
- **`references/design-system-catalog.md`** — eight published systems a project can **adopt** rather
  than invent. It sits beside `direction-vocabulary.md`'s refusal to be a style catalogue because
  adopting a documented system and shopping for a look are different acts: the borrowed-skin
  diagnosis applies to a run *claiming invention*, and adoption claims none.
- **`/redesign --canvas` · `--from-canvas` · `/art-direct --canvas`** — new **Phase 4.5** guards the
  intake with three halts: provenance, scope match, and encodability reconciliation against the
  system *as it stands now*, not when the canvas was drawn.

**The contradiction it surfaced, and its resolution** — an `/art-direct` direction is an
`independent` canvas by construction, which `/redesign`'s provenance check refuses outright. Both
rules are correct, and the existing build chain already answers it: step 1 codifies the direction into
the tokens **and** the idioms oracle, after which the new language *is* the system. **Re-draw, never
re-label** — editing a manifest to say `system` fakes the check instead of satisfying it, and lands
off-system code under a passing gate.

**Adapters needed no change** — all twelve `adapter.md` files are generic generators over
`<command-name>` / `<skill-name>`; none names a ui-ux command, so the new artifacts reach every tool
through `/setup-project` unchanged. The enumerating layer, `_ui-ux-pack-coverage.md`, gained a
`design-canvas` column recording the static-vs-editable split per tool.

**Also fixed, pre-existing on main** — `architecture.svg` (103 → 104 scripts), README (124 → 127
scripts; 222k → 228k lines), and a stale `.baseline-hashes`. Pack commands 134 → 135.

### The graph that reached no project (2026-09-10)

`build-graph.py --corpus=project` exists so an agent can size a blast radius without reading
files. Asked why a real Vue repo had no `.claude/_graph.json`, the answer turned out to be that
the project half of the graph had **never run anywhere**. Three independent causes.

**The warm was an instruction, so it did not happen.** `phase-4.0-preflight.md` told the AGENT to
run the build. Three real setups — a Vue SPA, a NestJS monorepo and a Flutter app — finished
`PASS, fail: 0` with no graph file, and `inject-blast-radius.sh` therefore hit its
`[ -f "$GRAPH" ] || exit 0` on every edit for the life of those projects. It is now step **5/5 of
`run-preflight.sh`**: advisory, so it can print `skipped`, but it can no longer be skipped. The
phase file now tells the agent to READ what preflight printed, and that `0 nodes` on a repo with
sources is a finding to surface, not a blank.

**`/*` inside a JSON string ate the alias table.** `re.compile(r'/\*.*?\*/', re.S)` cannot know
it is inside a string. `"paths": { "@/*": ["src/*"] }` opened a block comment at the alias KEY
that ran to the next real `*/` and swallowed `compilerOptions`; the file then failed to parse and
degraded silently to "declares no aliases" — on the stock Vite/Vue/React tsconfig, the most common
one there is. Two copies had it: `rank-source-files.py` and the inline python in
`module-boundaries.sh`, which meant the BOUNDARY hook was waving through every aliased import it
exists to check. Both now use a string-aware scanner. The fixture could not have caught this: it
carried a `//` comment only, and the bug needs a `paths` key AND a later block comment. It now
carries both, and fails against the old parser.

**TS/JS + Python was the whole resolver.** Added `.vue`/`.svelte` — the `<script>` block only, so
a template `href` and a `<style> @import` do not become specifiers — and `.dart`, where
`package:<self>/` resolves through pubspec's `name` while `dart:` and every other `package:` must
resolve to nothing. Measured on real repos: the Vue app went 381 → **1834** edges, the Flutter app
0 → **1648**. `module-boundaries.sh` accepts the same extensions, with Dart's specifier grammar
handled separately because a bare `models/x.dart` is relative to the FILE there, not to a source
root — resolving it as rooted could refuse a legitimate write.

**Why the language gap stayed invisible:** `build-graph.py` kept its own COPY of
`SOURCE_EXT`/`PRUNE`, and the project fingerprint hashed project files only. So the ranker learned
`.vue` while the cache still matched and served the old graph as current. `build-graph.py` now
imports the ranker by path, and the project fingerprint includes both scripts' size+mtime — the
producer is an input to its own output.

8 new assertions in `test-rank-source-files.sh` (26 total), 3 new hook cases (89 total).

### The delivery run: the engine that never ran, and the citation that got worse (2026-08-23)

The merge engine landed on 2026-08-23 and was then run against the two live product repos for
the first time. It **did not execute once**. 238 MERGE rows across both repos were listed for a
human, `apply-study-decisions.sh` exited 0, and not one byte of pack improvement reached an
existing file. This entry is the repair.

**Root cause — a script could not find its own checkout.** `~/.claude/scripts/<name>` is a
symlink INTO this repo. Every script derived its root as
`cd "$(dirname "${BASH_SOURCE[0]}")/.."`, which through that symlink is `~/.claude`, so
`$REPO_ROOT/scripts/merge-decide.py` pointed at a link `sync-to-global.sh` had never been re-run
to create. Seven repo files were missing from the global install and nothing detected the drift.

**Fixed**

- **Every script resolves its own symlink chain** before deriving a root — 41 scripts, including
  every secondary root (`pwd -P` resolves the *directory*, never the symlinked *file*, which is
  how `apply-baseline-sync.sh` came to print `WARN wire-rule-imports.sh not found beside this
  script` while it sat in the checkout, leaving **55 rules / ~82,475 tokens** in two repos
  imported by nothing). Framework *data* is checkout-first too, via `framework_path()`.
  Gate: `lint-setup-contracts.sh` **Rule 10**. Docs: CONTRIBUTING § 2a.
- **`apply-study-decisions.sh` no longer exits 0 with the engine missing.** The three reasons it
  might not run are no longer one predicate: `off` (the operator asked for `--conservative`) is
  a decision and exits 0; `broken` (engine absent / no python3) is an environment fault and
  **HALTs with exit 6** before writing anything. The state is resolved once per run and printed
  as `Engine:` in the header, which also ends the 169-identical-WARNs-per-run noise. The
  `REFUSED` message names the real cause instead of prescribing the flag already in effect.
- **THE ONE REAL KNOWLEDGE LOSS — the citation picker.** `apply-anchors.sh` took the first four
  top-level directories *alphabetically*. On a Vue 3 SPA that is `.husky/`, `.husky/_/`,
  `.playwright-mcp/`, `new-architecture-standalone/` — 1 git-tracked file and 0 source files
  between them — written into **118 of 118 artifacts**, over `src/assets src/components
  src/composables`, and logged as "Stale citations repaired: 94". The same code path on the
  NestJS monorepo produced a good answer, which is why copy-based testing never saw it: the
  defect is **layout-dependent**. Candidates are now ranked by the source files they actually
  contain; top-level dot-dirs and git-ignored dirs are excluded; and the staleness test splits
  on whitespace as well as commas, so the older space-separated citation is no longer read as
  one unresolvable token. An anchor carrying no citation line at all is now repaired instead of
  skipped forever. Gate: `scripts/test-anchor-citations.sh` — 6 sections, both layouts.
- **The `_codebase-scan.md` deadlock.** The preflight scored "filled" by counting `<TBD>`
  markers; a file whose sections are ABSENT has zero of them, so it preserved a 2,043-byte
  4-section scan forever while C2c failed the run nine times for the eight missing headings.
  Missing sections are now **appended as fillable templates** with the existing body preserved
  byte-for-byte. Gate: **Rule 12** holds the producer's list to C2c's.
- **The Phase-0 backup that silently didn't happen.** Freshness came from the directory's
  *mtime*, which a `git reset` had just refreshed, so a backup named `20260823-0515` looked
  younger than 60 minutes at 14:09 — and held one file. Age now comes from the name the script
  encoded, a candidate must actually cover the setup, and backup names carry seconds.
  Gate: `scripts/test-preflight-backup.sh`.
- **69 pack artifacts had frontmatter no YAML parser accepts** — always an unquoted scalar
  containing a colon-space (`description: … Output: …`). All 69 fixed at source, plus 38 more in
  `commands/` and `templates/` outside the packs. Gate: **Rule 11**. Its first draft was an
  always-pass: under this gate's own `LC_ALL=C`, ruby reads files as US-ASCII and stops raising
  the very error the rule looks for.
- **`apply-adapter-sync.sh` blamed the wrong thing.** Its summary hard-coded "opening `---`
  never closed" for all 11 malformed files, every one of which had a properly closed fence.
  It now reports what it counted.
- **`detect-tracks.sh` seeded `backend` from disk on a Vue 3 SPA** — self-reinforcing, since the
  artifacts it read were installed by the previous run of the same seed. A disk seed is now
  refused, with a reason, when this script computed an explicit signal for that track and the
  signal came back zero.
- **Phase 4.1 was named in no top-level contract** (`M44` added), which is why a run installed
  `recall.md` and not the hook it tells the reader to run, then failed itself for it.
  Gates: **Rule 14** (a phase's mandatory script must be named in the command that runs it) and
  **Rule 17** (a pack artifact may not prescribe a helper nothing installs).
- **Smaller, each measured:** Appendix A shipped `HAS_SEARCH=[[ … ]] && echo yes`, which is not
  an assignment — two `command not found` errors per run and a signal that could never fire
  (**Rule 15**); the study report emitted an unpaired `project-specific:start` marker that broke
  anchor balance in both repos (**Rule 16**); every audit remediation is now rooted at a path
  that resolves (**Rule 13**); C2v prints a fix; the skill-twin resolver now names the sections
  the archived twin carried and the kept one does not (it silently dropped three halt conditions
  from `component-playground`).

**Rule 4 was certifying its own suppressions.** `scripts/_setup-contracts-baseline.txt` lives
under `scripts/`, which was inside Rule 4's producer search path — so recording a dead trigger
made the rule find its name and stop reporting it. The rule now requires a producer to *assign*
the trigger (a prose mention no longer counts) and excludes its own baseline. 29 dead triggers
are recorded, one of them newly visible; `rtl_locale_detected` and `i18n_lib_detected` have real
extractors and correctly drop out.

**Proof, end to end, through the same drifted global install that delivered nothing at HEAD:** a
stale pack command (488 lines, 3 owner-authored lines, 31 pack-only lines missing) →
`ADJUST`, 1 file written, **31 of 31 pack lines delivered, 3 of 3 owner lines preserved, 0
lost**, backup taken, `_merge-decisions.md` written with a per-line proof.

**Gates: 19 → 22.** Added `test-merge-decide.sh` (already existed, never wired),
`test-anchor-citations.sh`, `test-preflight-backup.sh`. Setup-contract rules: 9 → 17. Every new
rule was proved by introducing a real violation, watching it fail, removing it, watching it
pass — which is how three of them were caught being always-pass.


### The setup now decides its own merges (M43) (2026-08-23)

**The requirement, in the owner's words:** *"that what setup do add new files and for existing
update it it compare and adjust it the setup must decide what to do enhance change or override
and the setup for the knowledge and other it keep mind the current but adjust it if replace is
safe do it and not loose any thing important."*

**Why** — a MERGE row was a dead end. `study-existing.sh` produced them and nothing could close
one except a person. Measured across two live repos: **235 MERGE rows**, 166 in the reference monorepo
(its own Summary: "Files with action needed: 166") and 69 in the sibling repo, against which
`apply-study-decisions.sh --include=replace,add` applied 22 ADD rows in 1.77s and printed
"Listed for human review: 171". The Phase-5 audit then refused the run for not doing work no
script could do, so in practice those files stayed stale forever.

**The insight that made it tractable** — "is this file different" is the wrong question, and so
is "does it contain project identifiers"; every classifier built on either produced false
negatives in the direction that deletes the owner's work. The right question is **did the packs
write this line?** A corpus of every distinct line that has ever appeared in any `*.md` at any
commit of this repo (5,367 blobs → 139,716 canonical lines) answers it per line. Of the 7,038
target-side lines those 235 rows put at risk, 60.3% are verbatim historical pack text.

**Added** — `scripts/merge-decide.py`, invoked automatically by `apply-study-decisions.sh`:

| verb | licence | measured |
|---|---|---|
| `NO-OP` | identical once the anchor is set aside | 1 |
| `OVERRIDE` | every deleted line is verbatim historical pack text | 163 |
| `ENHANCE` | the target is a strict *subsequence* of the pack — zero lines deleted | 12 |
| `ADJUST` | project content exists, all of it in sections the pack lacks; those are kept byte-for-byte and marked | 28 |
| `DEFER` | project content inside a section the pack also changed — a real merge | 30 |

**204 of 235 rows close automatically. DEFER is 12.8%, not the default.**

**The invariant is mechanical, not editorial.** Before every write the target is backed up;
after every write the file is re-read and checked, and **rolled back** if one unknown-origin
line, one resolving project token, or one `project-specific` region went missing. The run exits
3 if that happens, so a rollback can never be reported as success. `scripts/test-merge-decide.sh`
watches both nets catch a bad write by feeding the classifier a corpus that lies.

**Five real files the engine must never destroy, and does not**: the reference monorepo's
`tenant-isolation-reviewer.md` (75 lines of an *unanchored* `## Project-specific (<Project> V1)`
block, preserved byte-for-byte under ADJUST) and `env-diff/SKILL.md`, `ai/patterns/multi-tenancy.md`,
the sibling repo's `art-direct.md` and `code-reviewer.md` (all DEFER, files untouched). Audited
across both repos: **1,248 markdown files compared, 205 changed, 0 lost project knowledge.**

**Three things that are load-bearing and were each learned by watching something break:**

- **The HTML anchor is not sufficient protection.** the reference monorepo carries a `## Project-specific`
  heading in 274 artifacts and `<!-- project-specific:start -->` in only 254. Those 20
  hand-extended blocks are now protected as regions in their own right.
- **Detection must run on RAW lines.** `pack_substantive_sha8` strips ``[*_`]`` — correct for a
  hash, catastrophic for detection: it turns `E2E_EMAIL` into `E2EEMAIL` and eats `.env.tenant`.
  `lint-setup-contracts.sh` Rule 9 now fails the build if that normalization appears outside the
  hash.
- **A safety net that shares the classifier's corpus is not a net.** The first rollback fixture
  did not fire, because every leg of the check was derived from the same corpus the decision
  was. The token and region legs exist because of that failed fixture.

**Changed** — `apply-study-decisions.sh` defaults to `--include=replace,add,auto-merge`;
`--conservative` restores the old listing behaviour. Its bash `merge_additive()` was **deleted**
rather than left beside the engine's — two implementations of "merge without losing anything"
are two chances to lose something — and `--include=merge-additive` routes to
`--additive-only`. Rule 8 keeps it deleted.

**Fixed — the C2k/C2n contradiction, properly this time.** The earlier fix made C2n's *path*
half resolution-aware. Its *identifier* half was still a bare set difference, so on a clean
engine run against a real target C2n produced **43 KNOWLEDGE_LOSS errors on a run that lost
nothing**. Adding the two-condition token test (`resolves on disk` AND `absent from the packs`)
cut that to 13, and all 13 named old pack *example* text (`race_id`, `orders.place_order`,
`RelationOptions`) or framework files under their deployed spelling
(`../templates/snippets/instrumentation-parity.md`). C2n now asks the engine the **line-level**
question instead — `merge-decide.py --verify-pairs` — which is the same test the engine gates
its own writes on. It is deliberately *not* a token test over that corpus: the packs shipped
`DomainMiddleware` and `X-Product-Id` as examples, so a token test over history would shrug at
`ai/patterns/multi-tenancy.md` being overwritten, which is exactly the destruction C2n exists to
catch. The token test remains as the fallback when python3 or the engine is unreachable —
noisier, never quieter.


### Running found what nine passes of reading did not (2026-08-23)

**Why** — the first end-to-end run of `/setup-project` against two real projects (a NestJS
multi-tenant backend and a Vue 3 frontend) refused at Phase 5 in one and deadlocked at Phase 4 in
the other. Every defect below is a producer and its consumer disagreeing, where neither side is
wrong in isolation and nothing compared them. That is a class reading cannot reach.

**The two that made the run unwinnable.**

- **`C2k` and `C2n` were mutually unsatisfiable.** C2k refused the run until every MERGE row was
  applied; applying a MERGE row whose pack content *corrects a broken path reference* then made
  C2n fail with KNOWLEDGE_LOSS, because its detector was a pure `comm -23` over path-shaped
  tokens with no test that the token resolves. Doing the mandated work is what broke the audit —
  measured at a 40% collision rate over the first five merges attempted. C2n now counts only
  removed paths that **still resolve on disk** (`count_resolvable_lost_paths`). The false
  positive is gone and the true positive survives: a merge that rewrote a live
  `skills/alert-audit.md` into an absent `skills/alert-audit/SKILL.md` is still an ERR.
- **Phase 4 had no scripted exit.** `apply-study-decisions.sh` exited 4 on three skills installed
  in both shapes, the printed remedy (`--migrate-skill-shape`) exited 4 on the same three, and the
  Phase 5 audit then demanded the apply that could not run. The conflicting files had been
  committed since 2026-04-19, so **every run against that repo for four months installed nothing.**
  Two fixes: the run-wide abort is now proportional to blame (a pre-existing duplicate that blocked
  no row WARNs and the applied rows are kept; `--strict-shape` restores the old behaviour), and
  `--resolve-shape-conflicts` is a real scripted exit that picks the winner by **project
  knowledge**, not byte size. That inversion was measured too: the "small stubs" were the
  hand-curated project files and the large twins were generic pack text, 41% of one being
  boilerplate anchor block.

**The gates that could not see their own output.**

- **The cross-project-leak gate was blind to the one path its generator writes unbackticked.**
  `top-level: src/.` shipped into **225 of 254 anchored artifacts** of a repo with no `src/`
  directory, and `audit-anchoring.sh` reported "0 leaks", exit 0. The extractors are now
  independent and independently guarded (an unguarded failing `grep` under `set -e` was
  suppressing the `path:line` extractor entirely), and the `top-level:` tail is parsed and
  resolved like any other citation.
- **`apply-anchors.sh` hard-coded `^src/`** when reading top-level dirs out of the scan file it
  was already reading, and skipped already-anchored files — so the generator was fixed with no
  migration for what it had shipped. It now reads every entry, keeps only those that resolve on
  disk, excludes setup-internal dirs, and **repairs** a stale citation in place.
- **Anchoring emitted a global constant.** 255 anchored artifacts shared **six** distinct bodies
  (137 + 88 + 27 byte-identical). Anchors now carry a per-artifact `Where this applies here` line
  citing a real `path:line`, or an honest `Relevance UNCONFIRMED`; `audit-anchoring.sh` measures
  and reports uniqueness and fails under `--strict` when one block covers ≥60% of artifacts.
- **`C2c` passed vacuously on sections that do not exist** (heading absent → awk prints nothing →
  `grep -q '<TBD>'` false → "filled"): all eight mandatory semantic sections reported green on a
  truncated file. Heading presence is checked first now.
- **The `§ 15` recommendation floor was permanently waived** because "the parse produced nothing"
  and "the repo is tiny" were the same answer, `0`. A 226,080-line repo had a mandatory gate
  relaxed. Unparseable is now its own state and never relaxes anything.
- **Extraction honesty was entirely self-policed** — `audit-setup.sh` contained zero references to
  `_extracted-codebase.md`. New **C2v** re-runs check 7 externally: self-declared `check-7 FAIL`,
  a `[SAMPLED]` marker on the uncapped `## API surface`, `confirmed` without a ratio or below
  100%, forbidden quantifiers inside a sampled section, and a missing `## Coverage`.
- **New C2u** — a rule on disk that nothing imports never loads. **New C2w** — an installed command
  that tells the reader to run a file which does not exist.

**The rules were never loading at all.** `.claude/rules/README.md` says the `CLAUDE.md` @-import is
what makes them always-on, and `grep -rn '@\.claude/rules' scripts/ templates/phases/ commands/`
returned **empty** — the imports lived only in the greenfield baseline, which ENHANCE correctly
never applies. 221,560 bytes of always-tier rules in one repo and 99,763 in another, loading zero
times per turn. New `scripts/wire-rule-imports.sh` maintains one managed block in the project's own
CLAUDE.md, imports the foundational four unconditionally, and **refuses** to import pack rules past
a token budget rather than silently shipping either 0 or ~73,595 tok/turn. `apply-baseline-sync.sh`
chains it; `check-rule-budget.sh --target=<repo>` now measures a real project instead of only
`templates/`, and reports how many tokens of guidance nobody receives.

**Selection defects.**

- `detect-tracks.sh`'s installed-pack seed was **dead through the only documented invocation path**:
  `find` without `-L` over a symlinked `~/.claude/templates/packs` returned 0 of 887 files while
  `[[ -d ]]` passed. Also fixed in `lint-tool-parity.sh` and `verify-global-scope.sh`.
- `security` is now in the universal track list, as two spec files already claimed. It was selected
  only on a dependency signal, so a live multi-tenant seller portal ran at **0 of 18** security
  artifacts with every gate green.
- **`project_kind:`** (new, `templates/packs/_project-kind.md` + `scripts/detect-project-kind.sh`):
  browser-only artifacts are declined, not missing, on a headless API. 17.6% of one run's installed
  bytes were Core Web Vitals / bundle / INP content on a repo with zero `.vue` and zero `.tsx`.
- **Cross-pack command collisions** were handled only on the CREATE path. `refactor.md` ships in
  four packs; the ENHANCE path silently dropped every variant but one and never wrote
  `.claude/_command-variants.md`. M41 now runs where consumers actually are.
- **Ledger keys are shape-independent.** The flat→folder skill migration orphaned 29 keys and
  resurrected permanent human REJECTED decisions.
- **Ledger staleness is keyed on substantive content**, not the raw file sha. Cosmetic pack churn
  was re-opening **131 settled decisions per consumer repo per release**.
- **A deliberate pack shrink can now reach a project** (`ADOPT-PACK-TRIM`): the ratio ladder read
  every shrink as a downgrade and preserved the fat copy forever — 12 rules in one repo, ~12,000
  tokens of shrink stranded. Targets carrying real project knowledge are still protected.
- **Pack skill cross-references are rewritten to the shape installed in the target** on deploy.

**Contract defects.** Phase 1's shape table could not detect a NestJS monorepo (24 projects → shape
`single`, silently); a build-tool-manifest row now covers NestJS, Angular, Maven, Gradle, .NET and
Flutter. Phase 2.6.b compared one repo-wide count against every track's floor and so could not
detect a missing track. Appendix A returned `vue=yes` and nothing else — no Vite, Pinia, router,
i18n, UI kit or major version — and `rtl_locale_detected` / `i18n_lib_detected` had **no producer
anywhere**, which the vocabulary's own hard rule calls dead code. `grep -oP` (GNU-only, the single
line deciding which technical domains install) is gone. Machine contracts are read by KEY, never by
section number — a live profile carried the shape block under § 19 while the consumer read § 17.
Step 9's mandated `confirmed` and check 7's forbidden-quantifier list were mutually unsatisfiable;
the carve-out is a printed `<matched>/<present>` ratio. Two scripts announced backup directories
they never created.

**New gate #19 — `scripts/lint-setup-contracts.sh`.** Six mechanical rules over the class above,
ratcheted through `scripts/_setup-contracts-baseline.txt` with `--record`. Each rule was proven by
introducing a real violation, watching the gate fail, removing it and watching it pass.

### The three packs that claim to measure, and the two that shipped a pointer to nowhere (2026-08-22)

**Why** — testing, performance and code-quality all assert a measurement: correctness, speed,
health. So they share one failure mode, and it is the one this repo already named "rendered, not
asserted": a number stated rather than produced. Two of the three had largely learned it — `/run-tests`
treats the runner's exit code as the source of truth and `NOT-RUN` as a terminal state,
`performance-principles` calls an adjective where a number belongs a failed measurement. The places
where an unmeasured claim survived were both in **code-quality**, and both in the same command:
`find-module.md` retracted its invented `100 / 80 / 70 / 30` weights in prose and left `= 30.`
sitting four lines below the retraction, while `_examples/find-module.md` — the file a greenfield
project actually installs — still carried the complete table. The command whose closure verb is
`cite-or-halt` was shipping an uncited number, and shipping all four of them to the one install path
that has no alternative.

- **Five pack fallbacks re-cut, one deleted.** Four code-quality commands (check-health, pre-commit,
  review-changes, simplify) had their source `description:` rewritten for `/do` routing and their
  fallback frontmatter left at the old text — so the routing fix reached no greenfield project,
  which installs the fallback verbatim and routes on *its* description. `_examples/refactor.md` is
  deleted: a 20-line usage anecdote its own topic already disowned, while that topic's comment
  asserted the file did not exist. frontend and mobile deleted theirs for the same reason.
- **`/simplify` shipped two incompatible closed vocabularies** — `remove-dead` / `collapse-abstraction`
  in the frontmatter (which appear nowhere else in the repo) against `remove` / `inline` / `dedupe` /
  `rename-comment-out` in the body, closing with "That's the entire vocabulary." The router matched
  one and the executing agent obeyed the other. The body's set wins; it is also the canonical
  structural set in `align-discipline.md`.
- **Rule→pattern pointers now resolve in the installed layout.** `phase-4.2-apply.md` copies
  `ai-patterns/` into `ai/patterns/` while rules land in `.claude/rules/`, so a pack-relative
  `ai-patterns/<x>.md` or `../ai-patterns/` resolves to a directory no install has. Eighteen such
  pointers were fixed across code-quality (4), database (12, including two `references/<engine>.md`
  forms), performance (1) and testing (1). This is load-bearing: the pointer *is* the shrink
  strategy — ~770 tokens came out of `engineering-principles.md` on the promise that a reader can
  follow the reference to the depth, and `_topics.md` claimed ~1,300 for the same lift.
- **Four numbers nobody measured, removed.** A 30-line function cap imposed over whatever the
  project's linter already enforces, in a file that three sections later says to set the duplication
  gate "from your own baseline, not a published number"; `~90% of the need → refactor, ~50% → fork`,
  where the fraction of a need that existing code covers is not a computable quantity; an SLO
  example of `p95 < 300ms`; and a `< 60%` coverage trigger in the pack whose thesis is that coverage
  is a floor. Each replaced by what determines the answer. One contradiction went with them:
  `quality-principles` told you to wait for the *second* concrete use nine lines above telling you to
  extract on the *third*, "not the second (premature)".
- **~1,980 tokens off the always-loaded floor**, on top of the previous release's 2,025, across six
  rule files in five packs — including the two carried as debt (`security-principles`, which had
  *grown* by 77 characters under the release asked to shrink it, and `database-principles`).
  `scripts/_rule-budget-baseline.txt` needs `bash scripts/check-rule-budget.sh --record`.
- **Five `_version.json` bumps + CHANGELOG sections** (code-quality 1.8.0 extended; testing 1.6.0,
  performance 1.6.0, security 1.8.0, database 1.6.0). Four of the five had been missed:
  `CONTRIBUTING.md § 6` calls pack version bumps "the upgrade signal", so 42 changed testing and
  performance files would not have been offered to any existing project running
  `/setup-project --upgrade`. No script reads that checklist — `validate-pack-consistency` only
  checks that a declared version has a matching heading, which stays true when nothing moves.

### An edge gate, and the figures its own changeset invalidated (2026-08-22)

**Why** — eight review passes named one recurring defect class: **a reference that resolves as TEXT
but not as CONTRACT**. Every path in every instance resolved; what was wrong was the claim made
about what is inside the target. None of the eighteen existing gates could see it — they count,
they check that a path *exists* (`validate-pack-consistency` check 3 stats a `fallback:` and never
opens it), or they compare two catalogs of *names*. The catalog was verified; the edges were not.

- **`scripts/lint-handoffs.sh` (new, gate #18 in `quality-gates.yml`).** Four rules, each measured
  over the whole tree before it was kept: a fenced key-block dispatched to a named skill may only
  use keys that skill's `## Inputs` declares; `<path>.md § <section>` must name a section the target
  has; an `_artifact.md` name that prose uses and no script writes, one small edit from a name the
  scripts *do* write, is a drifted spelling; and an ordinal gloss about a scaffolded artifact must
  match the title the scaffolder emits. Known violations ratchet through
  `scripts/_handoff-baseline.md` (15 lines, 7 marked `REPAIR:`), where a line with **no reason
  suppresses nothing** and a line that stops reproducing WARNs to be deleted. FAIL-then-PASS is
  demonstrated both directions: restoring `extract-codebase-overview/SKILL.md`'s pre-fix `## Inputs`
  turns it red with 6 findings; reverting either repaired citation below turns it red again; the
  shipped tree is green.

- **Section anchors resolve by unique path suffix, not just by full path.** A citation like
  `frontend/rules/migration-frontend.md § …` is not a repo path, but exactly one repo file ends
  with it, so the target is not in doubt. That took the checked population from 88 citations to 127
  and surfaced 8 findings — every one hand-opened, every one real, all repaired here: three dangling
  anchors in `align/references/align-discipline-catalogue.md` (`§ lifecycle-hooks`,
  `§ default-true-wrapper-props`, `§ permission-gate` — the second was not inherited from
  `migration-frontend.md` at all, so the row now names the frontend command that actually owns it),
  a wrong anchor in `frontend/commands/add-feature.md`, two in the migration pack pointing at
  sections `migration-frontend.md` does not have, a **self-citation** in
  `migration-discipline-procedures.md` naming a section that file lacks — repointed at
  `migration-frontend.md § Frontend audit axes`, which carries the two-layer spec and the Section 0
  checklist verbatim — and `ui-ux/_topics.md` extracting from a `§ closure verbs` anchor on
  `align-discipline.md` that is not a section there. Bare basenames stay out, and now with the count that decides
  it: of 843 such citations, 532 name no repo file at all and 168 name a basename several files
  carry.

- **Three figures in the gate's own charter were corrected against the corpus they describe.** The
  header claimed 1061 of 1141 `§` citations name `.claude/` or `ai/` runtime artifacts; re-measured
  with the script's own walk, the tree it ships in holds 1158 citations of which **175** are runtime,
  96 cite a full repo path, 44 a unique partial path and 843 a bare basename. Rule 4's "retro-run
  over 2e77692" was a **reconstruction**, not a run: a plain run there finds 0 glossed ordinal
  claims, because the prose still spelled the artifact `_refresh-knowledge-extract.md` and the
  rule's scope test is a substring match. Both are now stated as measured, with the reconstruction
  recipe written down.

- **`templates/phases/phase-2-profile.md` and `extract-codebase-overview/SKILL.md` no longer
  attribute a rule to check 7 that check 7 does not have.** Both said an uncapped step makes Step 15
  check 7 assert `seen == present`. Check 7's rules reject an *undisclosed* sample only — a run that
  walks 12 of 40 controllers and writes `[SAMPLED: 12/40 files]` on `## API surface` passes it. The
  100% obligation belongs to the Step 2.5 denominator table cell (*"none declared → must be 100%"*),
  and both files now say which one enforces what.

- **Counts this changeset invalidated, re-derived rather than restamped.** `assets/architecture.svg`
  said 72 scripts under a fresh re-derivation date, in the same change that added the 73rd;
  `assets/terminal-sync.svg` reported `verified: 115 ok` from a capture whose method (`git ls-files`
  into a temp dir) excluded this change's own untracked files. The sync capture was re-run end to
  end in a throwaway `$HOME` against a copy of the tree this commit ships — `117 ok, 0 drift`, rc
  0/0/0 — and every elision row's arithmetic recomputed against the real 225- and 224-line outputs.
  `CONTRIBUTING.md` still said 17 blocking steps in three places (and 16 in a fourth) after the 18th
  landed, and told reviewers that a red `verify-readme-stats.sh` was the expected state on `main` —
  it was green at `5ffd22b`; that paragraph now states the real rule (wired in only once green) and
  the real failing cell. `docs/RETRIEVAL.md` said "seventeen gates" in the same diff that appended
  the eighteenth, and summed seven row-kinds to 659 when they total 665.
  `docs/setup-project-cheatsheet.md` still advertised `--plan` on `/setup-project` as **Universal**,
  a flag `commands/setup-project.md` mentions zero times and `templates/snippets/plan-flag.md`
  records as deliberately deleted.

### Five repairs to claims that outran their code (2026-08-22)

**Why** — each of these was a sentence that described a behaviour the executing file did not have.
A handoff no receiver reads, a routing row twelve adapters obey that contradicts the five files it
summarises, a trigger test that excludes one of its own command's seven categories, a fallback that
claims to keep every halt while dropping one, and a citation pointing at a paragraph about a
different failure. All five survive review for the same reason: they read as measured, and the thing
that would falsify them is one file away.

- **The Phase 1 → Phase 2 shape handoff now has a receiver.** `phase-2-profile.md § 2.0.a` passed
  `repo_shape` / `shape_signal` / `members` to `extract-codebase-overview`, whose `## Inputs`
  declared three inputs and did not include any of them, and whose Step 2 still re-derived the shape
  from workspace manifests — answering `single` for exactly the two shapes that publish no manifest
  (sub-manifest dirs in one git repo; a plain `server/`-beside-`client/` pair). The skill now
  declares all three as **required**, its Step 2 consumes `members` as the entry set (same order,
  one entry each, no additions or drops), a manifest scan is barred from re-answering the shape
  question there, and an absent `members` halts with `[SHAPE-INPUT-MISSING]` instead of defaulting.
  Step 2.5 buckets on those entries and halts when it has fewer buckets than members; Steps 3, 4 and
  the capped steps run per member over that member's own bucket rather than over the union. The
  remedy `phase-2-profile.md § 2.0.a` and `phase-5-verify.md § 5.1` prescribe — "re-run Steps 2 +
  2.5 with the handed-in member list" — now converges instead of re-running the same detection.

- **`templates/tool-adapters/_orchestration-sync.md` no longer teaches the noun-only routing test.**
  Its *Surface-type consolidation vs generic drift* row routed *"our buttons ignore the spacing
  tokens on the auth pages"* to `/unify-surfaces` on the strength of the noun "buttons", while
  `commands/{align,unify-surfaces,polish,do}.md` and `docs/COMMANDS.md` all route it to `/align` on
  the remedy. The file its own header calls the authoritative split, and which all twelve adapters
  cite, was the one place still wrong — so every non-Claude tool mis-routed. The row now states the
  remedy test, carries both worked cases verbatim, and says explicitly that no precedence rule
  against the *Design-token drift* and *Accessibility* rows is needed because it is the same test
  from the other side.

- **"ONE canonical wrapper" became "ONE canonical shared implementation."** The remedy test as
  written excluded one of `/unify-surfaces`' own seven categories: `validation` extracts a 3-part
  pipeline, not a wrapper (`commands/unify-surfaces.md § Validation pipeline`), so *"standardise
  form validation everywhere"* — a sentence the same description lists as a trigger — routed
  nowhere under a literal reading, with `/align` and `/polish` both barred. Corrected in all five
  places the phrasing had been propagated to: `commands/unify-surfaces.md`, `commands/align.md`,
  `commands/polish.md`, `commands/do.md` (row + precedence note), `docs/COMMANDS.md`.

- **The `_refresh-extract.md` rename is now fully applied.** `docs/REFERENCE.md` § "`<TBD>` markers"
  still said "Phase 0.2 internal → writes `_refresh-extract.md`", the premise the fix removed —
  the file is scaffolded in Phase 0.0 by `scripts/refresh-extract-checklist.sh:44` and *filled* by
  Phase 0.2 — and `commands/setup-project.md` still advertised 9 prose sections rather than
  § 1 auto + §§ 2-9 gated + §§ 10-12 recorded. Both corrected. `phase-0-backup-extract.md § 0.2`
  also cited `docs/REFERENCE.md:1089` as a recorded field failure for the dual-name bug; that
  paragraph documents mid-run interruption with a different fix, so the citation is replaced by the
  three lines that do support the claim (`refresh-extract-checklist.sh:44`, `audit-setup.sh:152`
  and `:183`) and the claim is downgraded from incident to mechanism. Its § 1 row said "read-only —
  never edit" twelve lines above an instruction to append the extraction tally to § 1; the row now
  states the one permitted append.

- **`templates/packs/mobile`** — `_examples/offline-sync-auditor.md` had dropped the
  `sync-engine-cosplay` halt (the one that operationalises a pole `_topics.md` claims is preserved)
  plus two delegated-floor rows, and `_examples/device-performance-auditor.md` one floor row, while
  `_topics.md` and the 1.8.0 changelog entry both claimed every halt and the whole table were kept.
  Under the fallback contract these files ship VERBATIM into a greenfield app, which for this pack
  is the common path, so the shipped artifact was the lossy one. Restored; both claims rewritten in
  countable form (11 and 14 halts, 9 invariants each, 9 and 10 floor rows) with the one deliberate
  drop per file named. The 1.8.0 entry's line figure (5,826) and its "no file outside the pack was
  touched" claim were both false — the count is re-measured with the command that produces it, and
  `assets/pack-matrix.svg` plus the README agent-count cell are named as the two coupled files.


### Three new packs, a memory read-path, and two gates that were promises (2026-08-20)

**Why** — the catalog grew from 20 tracks to 23 in one cycle, and a pack count is not a number in a
badge: it is a row in the registry, a floor in the preflight table, a detection block, a leakage-scan
alternation, a `/<name>` token in `docs/COMMANDS.md`, and a regenerated cheat sheet. Every one of
those is a place the count can silently disagree with the disk.

- **New packs — `data-engineering`, `finops`, `product`** (4 commands each). None is `always`: each
  needs a real signal (a warehouse, provisioned infrastructure, maintained product artifacts), so
  adding one as always-on would breach the Phase 2.6.a mix contract. Detection blocks in
  `scripts/detect-tracks.sh` gate them on dbt/SQLMesh/DAG layouts, infrastructure-as-code, and
  product artifacts respectively — where "product artifacts" means `ai/product/`, `docs/prd/`,
  `docs/product/` or a root `PRD.md` / `ROADMAP.md`, and explicitly **not** `ai/project-goals.md`,
  `ai/users-and-personas.md` or `ai/roadmap*`. Those four are written by /setup-project Phase 4.7b
  and by /roadmap, so keying on them would have fired `product` on every repo that had run either
  command once — always-on for the installed base wearing a detector's clothes. Content-gating
  them does not help: 4.7b populates them from extraction, so a non-stub copy is still ordinary
  framework output.
- **`templates/packs/_registry.md` went from 18 rows to 23.** `algorithms` and `align` had been pack
  folders with **no row at all** — undetected because the file's § "Drift detection" claimed
  `lint-tool-parity.sh` cross-checks rows against folders. It does not; it never opens the file.
  That claim is now corrected to name the real state (`lint-registry-drift.sh` is planned) and ships
  the one-line `diff` that actually checks parity.
- **`/recall`** (learning pack) — the loop could write memory but not read it. `ai/failures/_index.md`,
  whose entire value lands when someone is about to retry a failed approach, was effectively
  write-only. `/recall` adds retrieval and nothing else: the same stdlib BM25 that indexes the pack
  corpus, pointed at `ai/`, returning ranked `path:line` pointers and never a paraphrase.
- **`/ai-audit` + `/add-eval-set`** (ai-engineering) — a read-only six-axis sweep of an existing AI
  surface, and the retrofit that closes `eval-run`'s no-harness HALT.
- **`/delegate` could eat its own evidence.** Pointed at Refract's own clone, the relay dispatched an
  implementer into the tree holding its artifacts; one `git add -A` swept brief, logs and shim into
  that commit. Worse, a commit empties `git status` and moves HEAD, so `touchedFiles` and
  `delegate.diff` both went blank at exactly the moment the invariant broke — an empty diff that
  reads like nothing happened. The relay now refuses a self-target by default (exit `6`,
  `--allow-self` overrides), takes the diff and touched list against the **pre-run HEAD**, and names
  the commits in `git.commitsAhead` / `git.commits`. Relay 1.0.0 → 1.1.0.
- **CI: 14 blocking gates → 16.** Both additions already existed on disk, green and regression-tested,
  and were wired to nothing — an unwired gate is the same unenforced-promise class the repo polices
  everywhere else. `lint-overlay-catalog.sh` holds the regulatory-overlay catalog to its disk
  contents; `test-delegate-relay.sh` pins the relay fixes above in 9 sandboxed cases / 55 assertions,
  every repo under `mktemp -d` with a throwaway `$HOME`.
- **Silent zero-coverage closed.** `is_pack_path()` in `scripts/audit-stack-leakage.sh` hardcoded a
  pack list that omitted `ai-engineering` and `algorithms`, so 52 files got **no** stack-leakage
  scanning at all — silently, not as a failure. All 23 packs are now covered (20 via `is_pack_path`,
  3 via `is_universal_path`); the fix added 0 new warnings, so the hole was real but had not yet
  been paid for.
- **Counts reconciled against the disk**, not against each other: 23 tracks, 133 pack commands,
  86 pack agents, 194 commands total. `docs/setup-project-cheatsheet.md` now carries the commands
  that re-measure all three, because no generator emits them and only the track count is gated.
- **`CONTRIBUTING.md` § "Add a pack" was six steps and is now twelve** — it had omitted `CHANGELOG.md`,
  the doc-sync and cheat-sheet coupling, the detector block, the leakage alternation, and the floor
  table, and it pointed at `commands/setup-project.md` for a table that lives in
  `templates/phases/phase-4.0-preflight.md`. It also told contributors that "no pack ships a separate
  `CHANGELOG.md`" — 23 of 23 do, all using the string form.

### Public release as Refract — distribution, evidence, retrieval, and delegation (2026-08-20)

**Why** — the framework was a private, clone-and-run config. Published as
[adnanmokhtar/refract](https://github.com/adnanmokhtar/refract) under MIT, it needed the things a
public repo is judged on and a private one never needs: an install path a stranger will take,
evidence the output is good, and a way to find anything in 191k lines.

- **Plugin distribution.** `.claude-plugin/marketplace.json` + `plugin.json` — `/plugin marketplace
  add adnanmokhtar/refract` installs the command surface in one line. Validated with
  `claude plugin validate . --strict`. `docs/INSTALL.md` documents the three routes and states the
  plugin route's real limit: it delivers commands but not the `templates/` tree that fourteen of the
  fifteen commands read by path, so the sync remains the install.
- **Agent Skills convention.** All 98 pack skills moved from flat `skills/<name>.md` to
  `skills/<name>/SKILL.md` — the shape `templates/packs/README.md` already documented and that 7 of
  12 adapters already emit. `skills.sh.json` added for `npx skills add`.
- **New command `/delegate`** (+ `scripts/delegate-relay.sh`) — dispatch one bounded task to a
  different AI CLI, review its diff, commit it yourself. The relay never commits.
- **Trigger discipline.** Command `description:` frontmatter now states anti-triggers, not just
  capabilities — the router reads only the description when deciding whether to fire.
- **Retrieval.** `scripts/pack-search.py` — stdlib-only BM25 over ~5,150 row-shaped entries, offline,
  sub-second. Rows are pointers to prose, never replacements for it; narrative discipline files are
  deliberately unindexed. See `docs/RETRIEVAL.md`.
- **Benchmarks.** `benchmarks/` ships fixture projects with seeded, documented defects plus a scorer,
  so detection rate can be measured rather than asserted. No run is recorded yet, and
  `benchmarks/RESULTS.md` says so plainly.
- **Visual assets.** Four hand-authored SVGs, including a verbatim terminal capture that declares its
  capture conditions and substitutions.
- **Community files.** `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `LICENSE` (MIT).
- **Changelog hygiene.** Per-pack history moved out of `_version.json` `summary` blobs into
  `templates/packs/<name>/CHANGELOG.md`.
- **Naming.** Project renamed to Refract in prose. `sync-to-global.sh` writes
  `GEN_MARK="source: refract/commands/"` but still recognises the pre-rename marker, so an older
  install stays uninstallable via `--unlink`. The local folder name is unchanged by design.


### Adapter parity for path-scoped rules (`paths:` → each tool's native scoping)

**Why** — path-scoped rules (the new `paths:` frontmatter) are authoritative about their own scope, but the adapter rule-translation contract didn't consume `paths:`, so `migration-safety.md` would silently downgrade to always-apply on tools that support native per-file scoping. Closed the fidelity gap so the scoping survives translation.

- **Canonical contract** (`tool-adapters/claude-code/adapter.md`) — the cross-tool Rules row now specifies: copy a rule's `paths:` globs **verbatim** into the tool's native glob field; three tiers — native glob-rules (Cursor `globs:`, Windsurf `activation_mode: glob`, Continue `globs:`, Copilot `applyTo:`), native-hooks-but-no-glob (Qwen/Kimi → port `inject-path-rules.sh`), neither (Aider/OpenCode/Cline/Codex/Gemini → global + disclosure). `inject-path-rules.sh` is the one hook whose intent IS translatable (natively or by porting); the safety hooks still fall back as before.
- **Per-adapter recipes** updated: `cursor`, `windsurf`, `continue`, `copilot` adapter.md (map `paths:`→native glob, skip porting `inject-path-rules`); `qwen`, `kimi` adapter.md (port the hook to gain path-scoping, with a PreToolUse-`additionalContext` verify caveat).
- **Pipeline sync** — matched the same notes in `commands/setup-project-adapters.md` (the per-adapter translation matrix rows for cursor / windsurf / continue / copilot / qwen / kimi).
- **Compatibility:** nothing breaks on any of the 11 adapters — this is a fidelity upgrade (native scoping where supported) over the prior always-apply fallback. All parity gates (`lint-tool-parity`, `test-adapter-fixtures`) green.

### Path-scoped rules + always-loaded budget gate (prototype)

**Why** — dotclaude's rule model keeps per-turn context lean by loading most rules only near matching files; ours always-loads four rich foundational rules (~4,900 tok) by design. Adopted the *mechanism* as an additive tier without giving up the always-on foundation — and wired it for real (PreToolUse `additionalContext` is a confirmed Claude Code capability), not as convention-theater.

- **`inject-path-rules.sh`** (new, PreToolUse `Edit|Write|MultiEdit`, context-only) — reads a rule's `paths:` frontmatter globs, matches the target file, and injects the matching rule as `additionalContext` **once per session** (deduped on `session_id`). Glob support: `**`, `*`, `**/`, `/**`. Opt out: `.claude/.no-path-rules`. Needs `jq`; degrades to a silent no-op without it. Never blocks.
- **`migration-safety.md`** (new, path-scoped demo rule) — loads only near migration files (`**/migrations/**`, `**/alembic/versions/**`, `**/prisma/migrations/**`, …). Immutable-applied-migrations / reversible / expand-contract discipline. Costs zero tokens until you touch a migration.
- **`scripts/check-rule-budget.sh`** (new, CI-wired) — measures the *always-loaded* set (CLAUDE.md + `@`-imported rules without `paths:`), fails over a 6000-token budget; path-scoped rules are exempt. Reframes dotclaude's 1200-token diet to fit our deliberate always-on foundation: the gate forces any *new* rule to justify always-loading or become path-scoped. Current baseline: ~4,927 tok.
- **`.claude/rules/README.md`** (new) — documents the two-tier model.
- Tests: 5 new `inject-path-rules` fixtures (match / nested-match / no-match, content-asserted) → hook suite now **40 cases**; both new checks wired into `quality-gates.yml`.

Sync: `settings.json` (PreToolUse wiring), `.claude/GUIDE.md` (hooks + rules sections), `code-quality.md` enforcement note, claude-code adapter enumeration.

### New baseline commands `/ship` + `/catchup`, `/fix-bug --fast` hotfix mode, and a doc-drift signature/example detector

**Why** — the `poshan0126/dotclaude` review also surfaced command-level capabilities we lacked. Adopted the ones with no equivalent, authored as full specialists (premise + procedure + hard rules + failure modes), not thin wrappers:

- **`/ship`** (new, `templates/repo-baseline/.claude/commands/ship.md`) — the standalone delivery flow: stage → commit → push → PR with a confirmation gate at every irreversible step, a never-stage guard (secrets / build output / lock-churn / keys — reusing `secret-scan.sh` shapes), fast-forward-only push (halts on a diverged remote, never force-pushes), Conventional-Commit synthesis, and `--cleanup` for `[gone]`-upstream branches. Distinct from `/pre-commit` (a review *gate* that never authors) and from commands' own final PR steps.
- **`/catchup`** (new, `catchup.md`) — reseat context after `/clear`: read mode reconstructs branch state from `.claude/HANDOFF.md` + git commits/diff + `ai/status.md` and prints goal/done/in-flight/next/gotchas; `handoff` mode writes the note. Read-only by default. Ephemeral per-branch state — the sibling of `/learn-from-task` (durable `ai/` knowledge). Added `templates/repo-baseline/.claude/.gitignore` so `HANDOFF.md` + hook flag-files are never committed.
- **`/fix-bug --fast`** — emergency-hotfix mode: `hotfix/<slug>` cut from the production branch, ≤50-line bounded fix, one critical-path failing-test-first (not the full class), fast reviewer cascade, `[HOTFIX]` PR, and a **mandatory follow-up ticket** (full similar-bugs scan + generalized test + backport). Keeps the failing-test-first and root-cause invariants; hard-halts if the fix exceeds hotfix scope.
- **`doc-drift-scan`** (documentation pack → v1.2.0) — new step 8: verifies docs describe symbols *correctly*, not just that they exist. `SIGNATURE-DRIFT` (documented params/types/defaults vs the real definition), `EXAMPLE-DRIFT` (code examples traced against source), `CONFIG-DRIFT` (documented defaults vs code), `DEPRECATED-REF` (docs presenting an `@deprecated` symbol as current). Each finding cites both `<doc:line>` and `<src:line>`.

Sync: registered both commands in `docs/COMMANDS.md` (new "Baseline (every repo)" table) + `.claude/GUIDE.md`; bumped the documentation pack `_version.json` + abridged `_examples` mirror; regenerated `docs/CHEATSHEET.md`. All quality-gate validators green.

### Baseline hooks: harden `guard-destructive`, broaden `pre-edit-guard`/`secret-scan`, add `auto-test` + `notify`, add a fixture suite

**Why** — a review of the `poshan0126/dotclaude` kit found its deterministic safety hooks materially more robust than our baseline's. Adopted the wins (rewritten as our own, keeping our exit-2/stderr convention and jq-optional parsing):

- **`guard-destructive.sh`** — was 6 fragile `case` globs with a real bug (`*"git push --force"*` also matched and blocked the *safe* `git push --force-with-lease`). Rewritten: jq-with-sed-fallback command extraction; configurable protected branches (`CLAUDE_PROTECTED_BRANCHES`); correct force-with-lease allowance; and new guards for push-to-protected-branch (explicit refspec + bare-push-on-branch), `rm -rf` on `~`/`$HOME`/`$VAR`/system dirs, `DROP`/`DELETE`-without-`WHERE`/`TRUNCATE`, `curl|sh`, `dd`/`mkfs`, `/dev/` redirects, `chmod 777`, and accidental package `publish` (allows `--dry-run`).
- **`pre-edit-guard.sh`** — added certs/keys (`*.pem *.key *.crt *.p12 *.pfx`, `id_rsa`, `id_ed25519`, `credentials.json`, `.npmrc`, `.pypirc`), generated/minified output (`*.gen.ts *.generated.* *.min.js *.min.css`), self-protection of `.claude/hooks/*` + `.git/` + `secrets/`, and binary/archive/media extensions.
- **`secret-scan.sh`** — added connection-string-with-credentials detection (`postgres://user:pass@…`).
- **`auto-test.sh`** (new, PostToolUse, **opt-in** via `.claude/.auto-test`) — runs the matching test file after an edit; silent on success.
- **`notify.sh`** (new, Notification) — native OS notification (macOS/Linux/WSL) when Claude needs attention.
- Wired `auto-test` (PostToolUse) + `notify` (Notification) into `templates/repo-baseline/.claude/settings.json`.
- **`tests/hooks/run.sh`** (new) — 35 fixture cases across the three security-critical hooks, wired into `quality-gates.yml` as a blocking gate. Mirrors dotclaude's fixture-test practice, which we previously lacked.

Sync: updated `.claude/GUIDE.md`, the `code-quality.md` rule enforcement note, and the claude-code adapter hook enumeration.

### `/analyze-task` (business pack v1.1.0): fix `--resume` answer-folding + add `--decisions` one-pass path

**Why** — a real run exposed two gaps. (1) On `--resume`, the command appended a fresh `Gate answers` section instead of folding the confirmed answers into the existing `Resolved decisions` section — so the same decisions scattered across three places (`Open questions` + `Resolved decisions` + `Gate answers`), and the invented section violated the command's own sibling-shape parity rule (no sibling spec has it). The resume instruction said "append 4b only" but was silent on where the answers go, so the agent improvised. (2) Users who already decided everything in a prior Plan Mode discussion still hit the 4a→4b confirmation gate and had to re-answer — deciding twice.

- **`--resume` now specifies answer-handling** (`templates/packs/business/commands/analyze-task.md`): fold each confirmed answer into the existing `Resolved decisions` section (no new section), reconcile `Open questions` in place (`→ resolved: …` or remove), flip `Status` to `COMPLETE`, then append 4b only.
- **New `--decisions <plan-file>` (or inline) one-pass path** — when answers are supplied up front (e.g. a Plan Mode plan), emit 4a+4b in a single run with no gate. The gate guards against *guessing*; given answers, that risk is gone.
- **Phase 6 `Single decision-home` HALT** enforces it: a duplicate answers section or still-open answered questions is rejected and re-emitted. Same in-command HALT mechanism as the existing traceability/vague-AC gates (not a new shell validator → no fixture risk).
- **Synced**: source command + `_examples/analyze-task.md` (abridged — same resume line carried the bug) + `_version.json` (1.0.0 → 1.1.0) + `docs/FEATURE-LIFECYCLE.md` (analyze-task row notes the one-pass path). Adapter coverage unaffected (generic-translate spec command — no per-adapter special). doc-sync + pack-consistency validators green.
- **`/expand-task`** — checked whether it needed the same fixes: it does **not** (single-pass, no 4a→4b gate, no `--resume`, no decisions section → neither bug can occur). Instead documented the **cross-repo handoff rule** (`commands/expand-task.md` + `_examples/`): run expand-task in the *target* repo and anchor the brief to the upstream **Spec-ID** + real endpoints, so the handoff prompt consumes the shipped contract instead of inventing it; if a cross-repo spec already carries the target's half, skip expand-task and `/add-feature` against it directly.

### Docs deep-review: reconcile stale counts + contradictory simple-command lists

**Why** — a deep review of the top-level docs against the live repo found numbers that had drifted as packs / commands / adapters grew, plus a "simple-command count" that disagreed three ways (README said 7, COMMANDS said 5, REFERENCE said 6). Every number below was re-derived from the actual repo (`ls` / `grep`), not trusted from the prose.

- **`README.md`** — always-applied track list corrected to `code-quality · documentation · learning · security` (per `templates/packs/_registry.md`; previously omitted `learning` and wrongly added `business` / `testing`, which are now listed as signal-gated conditional tracks). Top-level command count `11 → 15`. Phase-file list reconciled with `templates/phases/` (`0, 1, 2, 3, 4, 4.0, 4.2, 4.6, 4.7, 4.8, 5, 5.0, 5.1, 5.5, 6`).
- **SYNC-04 — simple-command count unified to 7** across README / COMMANDS / REFERENCE (`/migrate /optimize /refactor /align /polish /audit /unify-surfaces`). COMMANDS gained the missing `/audit` + `/unify-surfaces` rows; REFERENCE gained the missing `/refactor` row. The progress-orchestrated subset (six; `/refactor` excluded — targeted-only) is now spelled consistently in both files.
- **`docs/setup-project-cheatsheet.md`** — added `kimi` + `qwen` to the tool-adapter keys; adapter count `10 → 12`; pack-catalog counts `41 commands / 51+ agents → 107 commands / 59 agents`.
- **`docs/REFERENCE.md`** — re-derived the `validate-align-artifacts.sh` shipped-check list directly from the script (12 mechanical per-finding checks + 3 run-level checks) and dropped the stale `v1.5.0 — 7 of 14 checks (589 lines)` figures (the script is now 923 lines).
- **`docs/COMMANDS.md`** — migration-pack command count `7 → 19`; align-pack command count `9 → 13` (with the actual command lists enumerated).

### Plan schema: add `## Goal` (required) + `## Approach` (optional) — implementation-plan best practice

**Why** — our `--plan` output was a strong *execution* spec (Context / Inputs / Outputs / Steps / Constraints / Verification / Status) but jumped straight into background — it never stated the **objective**, the **acceptance criterion** (the observable "done", distinct from the mechanical Verification commands), or the **out-of-scope**. That's the single most important part of an implementation plan, and it matches our own `think-simplify-surgical` rule ("transform imperative requests into verifiable goals"). It also had no slot for the **design rationale** (why this approach).

- **`## Goal`** (now a **required** section, top of the plan) — Objective (the why) + a single Acceptance criterion (observable success) + Out-of-scope / non-goals. The required-section count goes 7 → **8** (Goal, Context, Inputs, Outputs, Steps, Constraints, Verification, Status).
- **`## Approach`** (optional) — chosen design + why + alternatives considered + key risk (omit when the Steps are self-evident).
- **Wired through the whole loop, consistently:** the generator (`canonical-command-template.md` Phase 3.5), the contract (`.claude/plans/README.md`), and **both validators** — `execute-plan` reads the acceptance criterion as the bar (green commands aren't "done" if the criterion isn't observably true) + uses out-of-scope to reject creep; `verify-plan` ranks a plan whose Outputs landed but acceptance criterion is unmet as **DRIFTED**, not FULFILLED.
- Repo-baseline change — existing projects pick it up on their next `--refresh`.

### execute-plan — close 4 robustness gaps (read-before-write, resume, partial-failure, known-unknowns)

**Why** — a deep review of the repo-baseline `/execute-plan` against the baseline rules and multi-Output reality found the command strong but missing four guarantees a plan executor needs.

- **Read-before-write for Outputs** — Phase 3 now reads each MODIFY/DELETE Output *before* editing it, even when it's not in `## Inputs`. Honors `read-before-write.md` (you can't surgically modify an unread file; a DELETE needs its callers checked).
- **Resume / idempotent re-run** — Phase 2 detects already-`[x]` Outputs and resumes from the first incomplete one instead of redoing committed work.
- **Partial-failure recovery state** — on any mid-run halt (Constraint collision, red verification, stale abort), it now reports which Outputs committed + the Plan-ID revert range, and ticks only completed Outputs in `## Status` so a re-run resumes cleanly — instead of silently leaving a half-applied plan.
- **`## Known unknowns` execution policy** — the executor now resolves a deferred decision per the plan's stated criterion (logging the choice) or **stops and asks** when it's a genuine judgment call — never invents a resolution and buries it.
- Plus a **clean-tree precondition** + `--allow-dirty` escape hatch (per-Output commits shouldn't bundle unrelated dirty work). All additive (+10 lines); the command's voice/structure preserved.

### Fix: anchor structural citations now skip-listed (no more bare-citation false leaks)

**Why** — `apply-anchors.sh`'s round-one floor emitted its 5 structural citations as **bare** `codebase-profile.md:NN`. The anchoring leak scan (`audit-anchoring.sh`) skip-lists `.claude/*` tokens, but a bare `codebase-profile.md:NN` doesn't match that pattern, so each one is scanned and — finding no literal match in source — flagged as a cross-project leak. With 5 per anchored file across ~150 files that's hundreds of false leaks (observed: 852 on one project, 966 on another), then hand-normalized per-repo (non-durable — the next `apply-anchors --apply` re-introduced the bare form).

- **`apply-anchors.sh` build_block** — the 5 structural citations now emit as `.claude/codebase-profile.md:NN` (path-form, matching the provenance prose right above them). Because the leak scan already skip-lists `.claude/*`, these citations are now never scanned and can never false-leak. Durable: every future generation is correct, no per-repo hand-fix needed.
- **Scope note** — this fixes the dominant cause (the structural `codebase-profile.md` citations). Project-file citations embedded in extracted prose (e.g. `nuxt.config.ts:55`) are a separate, smaller case: they resolve to real files but aren't `.claude/*` skip-listed. A robust `token_in_target` bare-filename resolution was prototyped but **reverted unvalidated** — synthetic reproduction gave contradictory results, and a shared-auditor change should not ship without a reproduction against the real failing case.

### Refresh durability: C2s now catches structural shallowness, not just missing gates

**Why** — C2s (kept-command shallowness) only checked for missing safety *gates*. But a kept command can carry every gate and still be a 90-line stub missing the whole *structure* (decompose / validate / improve / failure-modes / output) — which is exactly how a consumer project's `add-feature` stayed thin (89 lines, all gates, vs the 402-line standard) even after C2s passed it. Gates alone could not guarantee a refresh never silently keeps a thin command.

- **`audit-setup.sh` C2s — second axis (structural depth)**: for every `KEEP-OURS` command, C2s now also compares its **section structure** to the pack counterpart and flags it when it's missing ≥3 standard sections (Phase 2 Organize / Phase 5 Update / Phase 6 Validate / Phase 7 Improve / Failure modes / Output / Invariants) **AND** is < 55% of the pack's length. The length gate spares complete-but-flat commands (a dense audit) from a false flag, while catching genuine stubs. The warning names both the missing gates and the missing sections, and recommends deepening to the standard's structure (keeping the command's agents + anchor block).
- Verified on a consumer project: the now-deepened build commands (add-feature 275, fix-bug 341, review-changes 335) are NOT flagged; the still-thin stubs (check-health 80, pre-commit 50, expand-task 65) ARE flagged for thin structure with their missing sections; the complete-but-flat `i18n-audit` (86 lines, ~57% of pack) is correctly spared. Warn-only.

### All-command review — completed the audit action-plan rollout + fixed align-gate count

**Why** — a parallel semantic review of all 107 pack commands (not line-count) found the surface is healthy: 99 were complete-and-correct (including dense short ones like `rollback-deploy`/`perf-audit`). Only a small, consistent set of real gaps remained.

- **`## What to do next` action plan added to 5 audit commands missed in the first rollout**: `backend/analyze-module`, `code-quality/check-health`, `learning/detect-drift`, `performance/bundle-perf`, `performance/profile-perf` — each now closes with the ordered MUST/SHOULD/OPTIONAL fix-list per `templates/snippets/review-action-plan.md`, like the other audit/review commands.
- **`align/align-gate`** — description said "10-check matrix" but the body defines a **14-check matrix**; fixed the description plus 4 stale "10 checks" references in the body (PASS verdict, self-correctness, two hard rules) so the count is consistent (matches `docs/REFERENCE.md`).
- The review's one ENHANCE candidate (`mobile/add-feature` prior-art gate) was a false positive — it already has a dedicated Prior-art gate; left untouched.

### Refresh: kept-command capability gaps must not stay silent (audit C2s)

**Why** — observed 2026-06-20 in a consumer project (a bespoke, hand-curated `.claude/`): a conservative refresh correctly chose `KEEP-OURS` for hand-written commands (`add-feature`, `fix-bug`, `review-changes`, …) over the longer generic pack versions — but those curated commands were missing standard safety gates (intent / prior-art / new-dependency / action-plan / coverage-gap / secret-scan), and nothing surfaced it. The user discovered the shallowness by accident. Preserving bespoke is right; hiding the capability gap is not.

- **`audit-setup.sh` C2s** (warn-only) — for every `KEEP-OURS` command row in `_refresh-decisions.md`, compares the kept curated command against its pack counterpart(s) for a sampled high-value gate set (prior-art / new-dependency / intent gate / `## What to do next` / sibling-shape / coverage-gap / secret-scan / change-brief / missing-agent). When the pack has a gate the curated lacks, it names the missing gates and recommends `/setup-project --refine` — without overwriting (conservative stays conservative). Commands with no pack counterpart (bespoke crown-jewels) are never flagged. Same "no silent gap" principle as C2l (rejected commands). Documented in `docs/REFERENCE.md`.
- Verified against a consumer project: C2s flags the counterpart-having shallow commands with their specific missing gates, leaves the bespoke commands (`design`, `onboard`, `tenant-safety`, …) untouched, and stays warn-only (audit still PASSES: fail 0). Warn-only checks aren't covered by the exit-code `test-validators.sh` harness; behavior verified by the per-command differential output.

### Review/feedback commands must end with a clear "What to do next" action plan

**Why** — a user ran `/review-changes` after `/add-feature` and couldn't tell *what to actually do*: the findings were grouped by severity (each with a fix), but there was no single ordered to-do at the bottom, so the reader had to assemble the next steps themselves. Read-only review/feedback commands exist to produce a list of things to fix — they should hand the user that list, ordered.

- **New snippet `templates/snippets/review-action-plan.md`** — canonical closing-section contract for read-only review/feedback commands: end every report with `## What to do next`, the findings re-expressed as ONE ordered numbered to-do (MUST FIX → SHOULD FIX → OPTIONAL), each step carrying `<file:line>` + Fix + Verify, then the closing steps (re-run the command, `/learn-from-task`, ship). Clean run collapses to one line. Sibling to `actionable-next-steps.md` (which routes *deferred* findings of fix-commands into follow-up slash commands); this one orders the *findings themselves* into a by-hand fix-list.
- **Wired into the entire read-only review/feedback family (14 commands)**: `review-changes` (full inline example), `security-audit`, `db-audit`, `perf-audit`, `threat-model`, `design-review`, `a11y-audit`, `i18n-audit`, `migration-review`, `audit-business`, `audit-distributed-tx`, `audit-iam`, `cost-audit`, `audit-knowledge` — each now ends with the `## What to do next` block. Framing is adapted per command (severity for most; **savings** for `cost-audit`; **recommended-actions** for `audit-knowledge`).
- **Synced** to a consumer project for every one of these installed there (`review-changes`, `security-audit`, `db-audit`, `perf-audit`, `threat-model`, `migration-review`, `audit-business`, `audit-iam`, `cost-audit`, `audit-knowledge`).

### ui-ux pack v1.3.0 — new `/redesign` command

**Why** — the pack had `/enhance-ui` + `/polish` (refine, structure preserved) and `/align` (drift enforcement), but no command for the genuinely-different job of **rethinking a page from scratch** — new layout + IA + UX flow — while staying inside the app's existing design system. `/enhance-ui` is the wrong tool for "this screen's whole structure is wrong"; forcing it produced restyles, not redesigns.

- **`commands/redesign.md`** — from-scratch page/flow rework with a **mandatory approval gate** (a concrete proposal is presented; no code is written until the user approves). Composes the pack's design specialists rather than hand-rolling: `design-system-architect` (system extraction in Phase 3 + conformance re-check in Phase 6), `ux-reviewer` (drives the Phase 4 IA/flow/micro-copy proposal), `ui-design-sweep` closure verbs (finish the rebuilt surface), and optional post-approval `design-iterate` (screenshotted visual variants of the approved structure). Phase 6 **renders** the rebuilt surface (Playwright) at each breakpoint × theme × locale to earn its RTL / a11y / responsive checkmarks — and prints `SKIPPED` rather than faking them when no harness is wired. Pre-requisites (clean tree + idioms populated + frontend PROJECT_KIND), Args (`--direction`, `--plan`), and a Failure-modes section. Frontend / mobile only.
- **Method-driven design quality** — the command is anchored to an **11-lens Design-principles rubric** (IA / visual hierarchy / layout & rhythm / cognitive load / states-as-first-class / consistency / a11y-by-design / mobile-first / locale-RTL / purposeful motion / micro-copy) so results come from method, not latent taste. Phase 4 now runs **diagnose → design → self-critique → structured proposal → gate → build**: it names the current page's failures against the rubric (cited) before designing, red-teams its own proposal before the gate, and presents a structured proposal (diagnosis → screen's job → direction → layout/IA → component map → state inventory → responsive → a11y/RTL → parity map → risks). Phase 6 emits a **design-quality scorecard** that must *measurably beat the Phase-4 diagnosis* on every targeted lens — "looks nicer" is not a passing bar.
- **Sync chain** — `_essentials.md` + `_topics.md` (strict cite_evidence; sections include prerequisites / args / failure_modes) + `_version.json` → 1.3.0 + `docs/COMMANDS.md` UI-UX table row + `docs/REFERENCE.md` section & TOC anchor. `validate-pack-consistency.sh` green (redesign resolves in both manifests).

### Refresh: rejected-command surfaces must stay discoverable (M35 rule 4 + audit C2l)

**Why** — observed 2026-06-20 in a consumer project: a lean refresh rejected the whole `ui-ux` pack on capability-overlap ("repo has v1 design-iterate/a11y/visual skills … would collide"), so `/enhance-ui` silently vanished — the deterministic study had classed it ADD, a manual `--reject` overrode that, and a follow-up review reported all-OK. The capability existed under other names; the *command surface* did not, with no breadcrumb.

- **`setup-project.md` M35 rule 4** — rejecting a pack **command** on capability-overlap (vs a same-name collision) is incomplete until BOTH: the rationale names the replacement (`→ use /<equivalent>`) AND a native same-named command routes to the curated equivalent (a real specialist, never a copy of the pack version, which assumes pack-only deps like `/align-recheck`). Agents/skills/rules are exempt — only commands are user-typed.
- **`audit-setup.sh` C2l** — warns (consolidated, one line) when an overlap-rejected command leaves neither a native router nor a `→ use /` breadcrumb. Rationale-filtered to the overlap family ("repo has" / "covered by" / "handled by" / "v1 has curated"); out-of-scope rejections ("not applicable", "out of scope") are exempt. Documented in `docs/REFERENCE.md`.
- **Consumer-project fix** — authored a native `.claude/commands/enhance-ui.md` routing to curated `design-iterate`(v1) + `/visual-check` + `/a11y-audit` + `ui-reviewer`; updated its ledger line. `/enhance-ui` now resolves and works; C2l confirms it passes (45 other overlap-rejected pack commands surface as a backlog to breadcrumb).

### Major-skills review — frontmatter consistency

**Why** — a review of the 8 global cross-cutting skills (the ones backing `/optimize`, `/polish`, `/audit`, `/migrate`) found them production-grade with no structural gaps, but surfaced two small consistency issues.

- **`name:` frontmatter added** to the 5 skills missing it — `architectural-diagnosis`, `api-consistency-audit`, `schema-consistency-audit`, `platform-conventions-audit`, `refactoring-sweep`. The 3 migration skills already had it. Without `name:`, every Cursor/Codex SKILL.md translation had to LLM-author the field; now it's mechanical.
- **Dangling reference fixed** in `architectural-diagnosis` — a cross-ref cited a non-existent "step 4.7" (the procedure only has steps 1–8); now points at the detector pass (step 4).

Pack bumps: code-quality 1.4.2, backend 1.3.2, database 1.1.1, mobile 1.3.2.

### add-feature / fix-bug / optimize command-suite hardening (SDLC audit fixes)

**Why** — a multi-agent review of the developer-loop commands (add-feature, fix-bug, optimize + refactor / audit and their sibling skills/agents) against the canonical 7-phase template surfaced 2 P0 SDLC violations and a set of P1/P2 consistency gaps. The suite was a genuine specialist family, but two paths shipped broken code and several contracts were advertised-but-unwired.

**P0 fixes**

- **repo-baseline `/fix-bug` is now failing-test-first (TDD).** Phase 4 was Reproduce → Diagnose → Fix → (then) test — fix-before-test, violating the canonical Phase-4-=-TDD mandate and diverging from the backend pack sibling. Reordered to Reproduce → Diagnose → **write FAILING test** → minimal fix → verify; Hard rule "Regression test before merge" → "Failing test BEFORE fix. Always."
- **mobile `/add-feature` trivial tier now requires tests.** Deliverable was `Code only.`, allowing untested feature code to ship and contradicting its own Phase 6 gate. Now `Code + tests` with a "tests ship every tier" invariant.

**P1 fixes**

- **Universal `--plan` flag wired** across optimize / refactor / add-feature (×3) / fix-bug (×2) via new `templates/snippets/plan-flag.md`; `/audit --plan` accepted as alias of `--plan-only`. The docs already advertised universal `--plan`; the commands now honour it.
- **`scripts/validate-audit-artifacts.sh` shipped** (was referenced 3× by `/audit` as a mandatory gate that did not exist). Checks `check_no_handwaves_audit_plan`, `check_p0_failure_mode_cited`, `--strict` `<file:line>` citations, actionable-next-steps, ledger gap-parity. "planned" flipped → present in audit.md + all 12 adapter docs + `_orchestration-sync.md`.
- **refactor vocabulary reconciled.** `refactorer` agent's 3 out-of-vocabulary verbs (value-object, conditional→polymorphism, reduce-fan-out) removed and routed to `/optimize`; `refactoring-sweep` skill now names `/refactor` as its core apply-engine consumer.
- **perf/db specialist agents wired into `/optimize`** (`performance-optimizer`, `query-optimizer`, `database-optimizer`) instead of inline reimplementation; `/optimize` named as the applier of the propose-only DB agents.
- **baseline ↔ backend `/fix-bug` locked as subset ↔ superset** via relationship banners + shared invariants snippet `templates/snippets/fix-bug-core.md`; baseline `ai/failures/` reads softened to optional.

**P2 fixes**

- backend `/add-feature` got its mandatory `## Phases applied` block.
- backend `_examples/{add-feature,fix-bug}.md` regenerated faithfully from their command sources (stale snapshots contradicted the source) + `generated-from` headers.
- halt-verdict vocabulary unified across the three add-feature variants via `templates/snippets/sibling-shape-halt.md` (aligned / drifted / no-siblings); `/review-changes` independent-pass handoff added to optimize / refactor / audit Next blocks.

Pack bumps: backend 1.3.1, frontend 1.1.1, mobile 1.3.1, code-quality 1.4.1.

### repo-baseline hardening — verification gate, secret scan, format-on-save, statusline, path-scoped rules

**Why** — a best-practice gap analysis (official Claude Code docs + dotclaude/showcase reference repos + senior-engineer write-ups) against the baseline surfaced six gaps versus what makes a setup "right the first time". Two levers drive first-time-correctness: a machine-checkable verification signal wired into the loop, and context discipline (load only what the task needs). The baseline had the breadth but was light on the per-turn verification signal and was not path-scoping track rules.

**What ships** —
1. **Verification gate** (`repo-baseline/.claude/hooks/verify-gate.sh`, Stop hook) — closes the "looks done" gap: when the session left uncommitted source changes AND a test command is detected AND it FAILS, blocks the stop (exit 2) so red tests get fixed instead of declared done. No-op when nothing changed / no runner / tests green. Opt-out `.claude/.no-verify-gate`. (Claude Code overrides a Stop block after 8 consecutive blocks, so it can't trap a session.)
2. **Secret scan** (`hooks/secret-scan.sh`, PreToolUse Edit|Write|MultiEdit) — blocks writes introducing 11 high-confidence credential shapes (sk-ant / OpenAI sk- / AWS AKIA·ASIA / Google AIza / GitHub gh*_ + fine-grained PAT / Slack xox / Twilio / private-key blocks / JWT). Conservative by shape to keep false positives near zero; skips `*.example`/test files; opt-out `.claude/.no-secret-scan`.
3. **Format-on-save** (`hooks/format-on-save.sh`, PostToolUse) — auto-formats the touched file via biome/prettier/ruff/black/gofmt/rustfmt/rubocop; never blocks (lint gating stays in `post-edit-check.sh`); opt-out `.claude/.no-format`.
4. **Statusline** (`repo-baseline/.claude/statusline.sh` + `statusLine` in settings) — surfaces the #1 constraint live: dir • branch • model • **context %** • cost. jq-optional.
5. **Path-scoped track rules** (`scripts/scope-rules.sh` + Phase 4.2 wiring) — idempotent frontmatter injector adds `paths:` globs to TRACK/DOMAIN rules in MULTI-track projects so a track's rules load only when Claude touches that track's source (no cross-track pollution). Single-track projects skip it; core baseline rules are never scoped.
6. **Listing-budget trim** — `audit` / `polish` / `unify-surfaces` / `optimize` frontmatter `description:` trimmed (total 8149 → 5373 chars, under the default skill-listing budget; `audit` was 2038 > the 1536 per-skill cap and got truncated). Trigger keywords + differentiators preserved; specialist depth stays in the body + docs.

Added `"$schema"` to `repo-baseline/.claude/settings.json`; new hooks wired alongside existing ones (additive — nothing removed).

**Files touched**: `templates/repo-baseline/.claude/{settings.json, statusline.sh (new), hooks/{verify-gate.sh, secret-scan.sh, format-on-save.sh} (new)}`, `scripts/scope-rules.sh` (new), `templates/phases/phase-4.2-apply.md`, `commands/{audit,polish,unify-surfaces,optimize}.md` (description only).

### migration pack v1.6.0 + align pack v1.7.0 — discipline rules split for the 40k always-on limit

**Why** — Claude Code truncates always-loaded files at 40k chars. `migration-discipline.md` was 79.5k and `align-discipline.md` 94.4k — **roughly half of each rule was silently never loaded** in every session, and project copies + a global symlink multiplied the waste (one consumer project carried 176k of truncated rule text; a global `~/.claude/rules/` symlink loaded migration rules into every project including non-migration V1 repos).

**What ships** — each rule split into an always-on core (<40k) + two on-demand companions under `references/` (content relocated **verbatim**, zero rewording): `<name>-discipline-procedures.md` (tier specs, contract template, full halt elaborations, tool-agnostic procedures, operational protocols, enforcement matrix) + `<name>-discipline-catalogue.md` (worked examples, anti-pattern catalogue, per-tool dispatch tables). Core keeps the philosophy, tier rules, anti-bloat gates, all halts (12-13 compacted with pointers), Must/Must-not, and the structure-vs-behaviour axis table. The "procedures are inlined here" contract is replaced by the **rule-bundle contract**: core + 2 references = ONE discipline; every adapter bundle ships all three (`_migration-pack-coverage.md` / `_align-pack-coverage.md` § Rule-bundle requirement). Manifests declare the pair (`rule_references:` in `_essentials.md`, `reference-pair` topic in `_topics.md`).

**Deployed**: slim cores + references pushed to the downstream consumer projects; global `~/.claude/rules/migration-discipline.md` symlink removed (double-load + loaded migration rules in V1/non-migration repos); one project's 85.6k CLAUDE.md relocated to 29.5k (4 sections → `.claude/references/`, verbatim).

**Files touched**: `templates/packs/migration/{rules/migration-discipline.md, references/* (new), _essentials.md, _topics.md, _version.json}`, `templates/packs/align/{rules/align-discipline.md, references/* (new), _essentials.md, _topics.md, _version.json}`, `templates/tool-adapters/{_migration-pack-coverage.md, _align-pack-coverage.md}`.

### learning pack v1.2.0 — oracle provenance + approval stamp; honesty clause on simple-surface summaries

**Why** — gap surfaced by reviewing an external repo (HosamZewain/ai-assisted-development-framework): we enforce `<path:line>` citation discipline on migration artifacts while the oracle they all trust (`_extracted-idioms.md` / `_extracted-codebase.md`) was unverified, uncited at claim level, and auto-trusted the moment `/setup-project` wrote it — the Trusted Summary anti-pattern applied to our own pipeline. Separately, simple-surface run summaries reported only the positive space (`Tests: N/N passing`) with no declaration of what was NOT validated.

**What ships** —
1. **Provenance discipline** (`templates/phases/phase-2-profile.md § Provenance discipline`): every claim in `_extracted-codebase.md` / `_extracted-idioms.md` / `_extracted-business.md` / `_refine-extract.md` is `[found: <path:line>]` (resolving citation = marker), `[inferred: <basis>]`, or `[unconfirmed]`; `_extracted-business.md`'s pre-existing `[CONFIDENT]/[INFERRED]/[UNKNOWN]` maps 1:1. Uncited + unmarked claims join the mechanical-halt family in `extract-codebase-overview § Mechanical halt`. Downstream contract: Phase 4 generators anchor only to `[found:]`; migration/align oracle readers treat `[inferred:]` as needs-source-check, never close findings against `[unconfirmed]`. Step 15 provenance sweep + stdout counts.
2. **Oracle approval stamp** (`§ Oracle approval`): `approved_by:` / `approved_hash:` frontmatter on `_extracted-idioms.md` + header lines on `_extracted-codebase.md` — empty at generation, human-stamped after review, hash-mismatch flags "changed since approval". New **check 9 in `/setup-project-health` (v1.1.0)** — warn-only, prints the paste-ready stamp command.
3. **Honesty clause** on the 5 simple-surface command summaries (`/migrate`, `/optimize`, `/align`, `/polish`, `/unify-surfaces`): mandatory `Not validated:` / `Risks:` / `Revert:` lines close every run summary; `Tests: green` without naming the negative space is forbidden (hard rule added per command).

**Files touched**: `templates/phases/phase-2-profile.md`, `templates/packs/learning/{skills/extract-codebase-overview.md, skills/extract-business-context.md, _essentials.md, _topics.md, _version.json}`, `commands/{setup-project-health.md, migrate.md, optimize.md, align.md, polish.md, unify-surfaces.md}`, `docs/{COMMANDS.md, REFERENCE.md}`.

### code-quality pack v1.4.0 — `change-brief` skill (the comprehension gate)

**Why** — "if you can't explain the code, it isn't yours" was advisory in `engineering-principles.md § AI-assisted development` with zero enforcement: AI code accepted because it ran, defect surfaces in production weeks later, nobody can navigate the code that caused it.

**What ships** — **new `templates/packs/code-quality/skills/change-brief.md`**: every non-trivial change carries a 5-field brief (What / Why this shape / Edge cases / Blast radius / Verified by) in the commit/PR body. Mode A generates (reading the actual diff, citing the convention/idiom/ADR the shape follows — a shape that follows no convention surfaces the missing-idiom-or-ADR decision before merge); mode B validates mechanically (field presence, hand-wave grep — `should work` / `looks good` / `standard approach` fail, citation check — ≥ 1 resolving `<path:line>`/ADR per explanatory field, echo check — diff paraphrases fail, verification check — future tense / modals fail). Writing the brief takes 2 minutes when the change is understood and is impossible when it isn't — that asymmetry is the gate. Dispatched by `/pre-commit` (new Comprehension-gate step in Phase 6; missing/failing brief is a blocker) and `/review-changes` (universal dispatch alongside `code-reviewer`). Trigger tiers scale with risk (> 20-line diff, new dependency / public symbol / abstraction, I/O-auth-payments touch, error-path / default / permission-gate change); typo fixes, mechanical renames, formatting, lockfile-only changes exempt — no manufactured ceremony.

**Files touched**: `templates/packs/code-quality/{skills/change-brief.md (new), rules/engineering-principles.md, commands/pre-commit.md, commands/review-changes.md, _essentials.md, _topics.md, _version.json}`.

### mobile pack v1.2.0 — `render-discipline` rule (rebuild / re-render waste) + `/optimize` + `/audit` wiring

**Why** — rebuild-waste guidance (the Flutter "fetch + setState at screen root" defect: works first run, rebuilds the whole screen per keystroke) lived as prose in `references/flutter.md` with no detector in `/optimize` or `/audit` — review skims past it because every test passes.

**What ships** — **new `templates/packs/mobile/rules/render-discipline.md`**: 8 shape-based detectors (oversized-state-scope, side-effect-in-build, missing-stable-subtree, unstable-list-item-props, unvirtualized-list, animation-rebuilds-subtree, store-overinvalidation, logic-in-view) with per-framework fingerprint tables for Flutter / React Native / Jetpack Compose / SwiftUI. Closure verbs: `scope-state-down`, `move-to-lifecycle`, `extract-const-subtree`, `memoize`, `virtualize-list`, `scope-animation`, `select-store-slice`; logic-in-view routes to `/align` (architecture finding wearing a perf costume). Every fix requires a measured before/after rebuild-count or frame-time delta; blanket defensive memoization is itself flagged (over-abstraction). Wired into `/optimize` (Performance class + render-waste verb list) and `/audit` (runtime-perf axis, stack-routed via `PROJECT_KIND`). Enforcement: flutter_lints const rules + DevTools rebuild stats, eslint-plugin-react-perf + Profiler, Compose compiler metrics in CI, `Self._printChanges()` + Instruments.

**Files touched**: `templates/packs/mobile/{rules/render-discipline.md (new), _essentials.md, _topics.md, _version.json}`, `commands/{optimize.md, audit.md}`, `docs/REFERENCE.md`.

### align pack v1.6.0 — `unhandled-io` detector (happy-path-only I/O) + `/audit` unhandled-I/O pass

**Why** — the canonical AI-generated-code defect (works first run, crashes/hangs on the first failure) had no universal detector: frontend fetch-in-component was caught as missing-UI-states, swallowed errors as silent-catch — but an I/O call with NO error path at all (no catch, no error-return check, no timeout, no failure surfacing) in services / jobs / queue handlers / CLI paths had no mechanical surface.

**What ships** — **new `unhandled-io` functional class** in the align pack. 11 universal named classes (6 structural + 5 functional); 12 detectors incl. stack-specific. Detector 11 in `detect-drift`: enumerate I/O sites from `_extracted-idioms.md` primitives → trace failure path → caller-chain cross-check before flagging (caller-handled rejections are NOT findings). Closure: `replace-with-shared` (project's wrapped I/O primitive); no per-site hand-rolled try/catch — missing primitive halts to `/setup-project --refine`. Tier: standard floor for hot-path / user-facing sites; write-path I/O (DB mutation / queue publish / payment) ALWAYS ≥ standard. `validate-align-artifacts.sh § check_scan_report_evidence` regex extended; `is_structural_class` unchanged (functional routing: idiom-citation budget applies, net≤0 does not). `/audit` gains the **unhandled-I/O pass** (runs with the scale-lens wave; findings rank P1 correctness; regression test in same commit). Counts synced across discipline rule, scan/recheck commands, skills, ledger pattern, `_essentials`, `_topics`, docs, `_align-pack-coverage.md`.

**Files touched**: `templates/packs/align/{rules/align-discipline.md, skills/detect-drift.md, skills/find-and-align.md, commands/align-scan.md, commands/align-recheck.md, ai-patterns/align-ledger.md, _essentials.md, _topics.md, _version.json}`, `scripts/validate-align-artifacts.sh`, `commands/{align.md, audit.md}`, `docs/{COMMANDS.md, REFERENCE.md}`, `templates/tool-adapters/_align-pack-coverage.md`.

### `/audit --assess` — senior-engineer narrative assessment mode (new flag)

**Why** — `/audit` is fix-it oriented (scan → rank → execute) with `--plan-only` as the executor-handoff alternative. Neither produced what users keep asking for when they paste a long "evaluate the entire frontend / backend codebase deeply across architecture / SOLID / DRY / scalability / maintainability / styling / design-system / etc., report what's good / what to improve / what to unify / what to extract / what to simplify / what to redesign / what to remove / what to optimize" prompt. That request is a **narrative senior-engineer assessment for a reader** (tech lead / stakeholder / new joiner), not a ranked closure-verb checklist for an executor. The decomposition existed across `/audit + /polish + /unify-surfaces + /align + /optimize`, but the simple-surface answer was missing. Users were either running all 5 commands and merging by hand, or pasting the long prompt and getting hand-waved prose without `<file:line>` citations.

**What ships** — **`--assess` mode added to `commands/audit.md`** (mutually exclusive with `--plan-only`). Same Phase 1 eight-axis scan as today (architecture, SOLID + clean code, security, DB perf, runtime perf, scale + resilience, infra, observability). Different rendering:

- Phase 3a short-circuit: skip ranking + execution; author `ai/audit/assessment.md` with **exactly 8 top-level sections in order**: (1) What's already good, (2) What needs improvement, (3) What should be unified, (4) What should be extracted or shared, (5) What should be simplified, (6) What should be redesigned, (7) What should be removed, (8) What should be optimized.
- **Stack-conditional rendering** — frontend-* inlines component / composable / state-management / routing / styling / design-system / a11y / typing narrative; backend-* (NestJS / Django / Rails / Spring / FastAPI / etc.) inlines module / DTO / validation / guards-interceptors-filters / repository / transaction / API-design / testing narrative; mobile / data / serverless inherit the 8 sections with stack-appropriate emphasis. Agent reads project vocabulary from `_extracted-idioms.md`.
- **Anti-hand-wave discipline preserved** — every claim cites `<file:line>`; same grep that `--strict` enforces on the ranked fix-plan rejects `etc.` / `several places` / `multiple endpoints` / `appears to`. Empty-praise prose ("the code is well organised") is forbidden — each strength names a specific artefact.
- **Closes with paste-ready `## Actionable next steps`** per `templates/snippets/actionable-next-steps.md`: routes each section to its execution command (`/optimize` for arch + redesign + simplify, `/unify-surfaces` for unify, `/polish` for backend API consistency + frontend tokens, `/align` for convention drift, `/security-audit` for deep security pass, `/audit` no-flag to execute, `/audit --plan-only` for ranked fix-plan).
- **Read-only** — no commits, no `progress.md` advance, no `plan.md` written. Distinct artifact: `assessment.md` next to `plan.md` (`--plan-only`) and `final-report.md` (default execute).

**Distinct from siblings**:
- `--plan-only` writes `plan.md` — ranked P0–P4 fix-plan with closure verbs + citations — executor handoff.
- `--assess` writes `assessment.md` — 8-section narrative prose — reader handoff.
- Default execute writes `final-report.md` after fixing.
- Same Phase 1 scan underneath; only rendering differs.

**Files touched**:
- `commands/audit.md` — new `--assess` flag in args + description + examples + Phase 3a short-circuit spec + two stack-flavoured output examples (Vue storefront + NestJS backend).
- `docs/COMMANDS.md` — glance-row updated; new `### --assess` subsection in the `/audit` doc.
- `docs/REFERENCE.md` — `/audit` row in the simple-commands table includes the three-modes description.
- `templates/tool-adapters/{12 adapters}/adapter.md` — Audit-pack bullet adds `assessment.md` artifact + three-modes description (single-line patch consistent across all 12).
- `templates/tool-adapters/_orchestration-sync.md` — `validate-audit-artifacts.sh` planned-row updated to validate the 8 sections + `## Actionable next steps` when `--assess` is used.
- Adapter coverage docs unchanged — `ai/audit/**` glob already covered.
- Global `~/.claude/commands/audit.md` (symlink) auto-propagates.
- Downstream: the consumer projects' `.claude/commands/audit.md` resynced.

### `/unify-surfaces` — surface-type unification orchestrator (new top-level, frontend-only)

**Why** — `/polish` polishes per-axis (tokens / rhythm / motion / type-scale / states / contrast / etc.) across surfaces; `/align` closes per-class structural drift. Neither does what users keep asking for: *"unify all tables and forms across the entire codebase. If a page has a title, one unified header. If a page has tabs, one tab design. List filters move into one unified filter panel. Buttons / colors / spacing / styles / interactions consistent. Forms aligned with consistent spacing + layouts + input structures. Validation handling unified — frontend validators, error states, required-field handling, API-validation errors displayed consistently."* That request is **typed by surface category**, not by axis. The closest workflow today is `/ui-sweep --first-run` → `/align` (`duplicated-surface-styles`) → `/polish` → `/ui-crawl-fix --verify` — 4 commands the user has to know to chain. And **form-validation pipeline unification** (frontend validator + error rendering + API-error mapping as one extracted system) was emergent across 3 generic detectors with no first-class command.

**What ships** — **`commands/unify-surfaces.md`** (new ~280-LOC orchestrator). Sibling to `/polish` / `/migrate` / `/optimize` / `/align` / `/refactor` / `/audit`. Single command:

- **7 default surface categories**: tables, forms, headers, tabs, filters, buttons, validation. `--surfaces=<list>` narrows.
- **Per category, in parallel where independent** (foundation order: buttons → headers / tabs / forms / tables / filters → validation):
  - **INVENTORY** — find every consumer of this surface type (per-category detection signals stack-conditional, listed in command spec).
  - **DECIDE CANONICAL** — `_extracted-idioms.md § Wrappers` if named there; else cluster by shape and pick most-used; else halt + ask.
  - **EXTRACT / EXTEND** — extend the existing shared wrapper (Reuse-Before-Create), or extract a new one. Add to `_extracted-idioms.md § Wrappers` in the same commit.
  - **MIGRATE CONSUMERS** — rewrite every non-canonical consumer in **one cascade-rewrite commit per category** (per-consumer commits hide unification).
  - **VERIFY** — typecheck + lint + scoped tests + visual-regression on non-target surfaces (must not change pixels).
- **Validation pipeline (special-cased)** — extracts a 3-part system, not a single wrapper:
  1. Frontend validator composable (`useFormValidation()` or project-specific).
  2. Error rendering primitives (`<ErrorList>` + `<FieldError>` with one convention for placement + tone + required-field marker + summary placement).
  3. API-validation-error mapper wired as a global response interceptor; turns server `{field: [msg]}` into field-level errors the composable attaches.
  Migration order: ship 3 primitives → wire mapper → migrate forms one at a time (each removes its bespoke validator + bespoke error renderer + bespoke server-error handler).
- **Stack scope**: frontend-* / mobile-web / mobile-rn only. Halts on backend / data / library / CLI / mobile-native with redirect to `/polish`.
- **Multi-day workflow** — `ai/unify-surfaces/progress.md` matches the `/migrate /optimize /align /polish /audit` pattern. Same common flags (`--status`, `--resume`, `--re-audit`, `--refresh`, `--restart`, `--ignore-ledger`, `--max-parallel`, `--exclude`, `--surface-blockers`, `--dry-run`). Plus category-specific: `--surfaces=`, `--canonical=<category>=<wrapper-path>`, `--keep-ad-hoc=<glob>`, `--validation-library=<name>`.
- **Ends with paste-ready next steps** per `actionable-next-steps.md` snippet contract — surfaces skipped consumers, halted categories, and follow-ups (`/enhance-ui` for visual iteration after unification; `/polish --focus=<verb>` for residual axis drift; `/ui-crawl-fix` for mechanical findings on the now-unified wrappers).
- **Validator** `validate-unify-surfaces-artifacts.sh` is **planned**: per-category inventory completeness, canonical-wrapper-decision evidence, idioms-update co-commit, Reuse-Before-Create violations.

**Differentiation vs siblings**:
- **vs `/polish`** (frontend) — `/polish` is axis-typed (per-surface, across 18 axes); `/unify-surfaces` is surface-type-typed (per-category, across the project). They compose: unify the wrappers first, then polish each canonical wrapper to spec.
- **vs `/align`** — `/align` closes any `duplicated-surface-styles` finding via `extract-to-shared`; `/unify-surfaces` is opinionated about WHICH surface types to consolidate AND drives a per-category 5-step pipeline (inventory / decide / extract / migrate / verify) plus the special-cased validation pipeline.
- **vs `/enhance-ui`** — single-area iteration with style variants; this is whole-project type-level consolidation.
- **vs `/ui-sweep`** — measurement + HTML report + flow-based phasing; this is type-level unification with cascade-rewrite commits.
- **vs `/ui-crawl-fix`** — mechanical wrapper-level patches against `/ui-crawl` findings; this is surface-type-level extraction + migration.

**Sync chain** (per `feedback_full_sync_chain` discipline):
- `commands/unify-surfaces.md` (new)
- `docs/COMMANDS.md` — TOC, glance table row, dedicated `## /unify-surfaces` section with 7 categories table + pipeline + validation pipeline + flag block + output sample.
- `docs/REFERENCE.md` — "The 6 simple commands" section (was 5) + flag table; row added with frontend-stack scope + 3-part validation pipeline note.
- `README.md` — top-level table row added; "seven simple-surface commands" updated (was six).
- `templates/tool-adapters/_orchestration-sync.md` — purpose line, validator table (planned), hook globs (`ai/unify-surfaces/**`), brace-list `{migrate,optimize,polish,align,refactor,audit,unify-surfaces}` propagated.
- `templates/tool-adapters/_registry.md` — Simple-surface row updated; planned `unify-surfaces-parallel.sh` parallel-orchestrator entry added.
- `templates/tool-adapters/_discipline-enforcement.md` — `ai/unify-surfaces/progress.md` ledger entry; pack-ecosystem command list updated.
- `templates/tool-adapters/{12 adapters}/adapter.md` — Unify-surfaces pack bullet inserted after Audit bullet; orchestrator list in Actionable next steps universal contract includes `/unify-surfaces`.
- `commands/do.md` — intent → routing table row + ambiguous-disambiguation row + 3 routing examples + bottom command list.
- `CHANGELOG.md` — this entry.

**Distinct from siblings** — `/polish` (axis-typed across 18 axes; per-surface), `/align` (any-class structural drift), `/enhance-ui` (single-area iteration), `/ui-sweep` (HTML report specialist), `/ui-crawl` + `/ui-crawl-fix` (Playwright crawler + wrapper-level mechanical fix). `/unify-surfaces` is the simple-surface entry that explicitly types by surface category and runs the full extract-and-migrate pipeline.

### `/ui-crawl` + `/ui-crawl-fix` — Playwright cross-route QA crawler + wrapper-level auto-fixer (ui-ux pack v1.2.0)

**Why** — pre-`/ui-crawl`, surfacing regressions across 100+ routes was a manual click-through; `/ui-sweep` is the right tool for quarterly UI/UX cadence (HTML report, baselines, hierarchy metrics) but too heavy for "did the design-token change break anything". Needed a fast, repeatable, machine-readable crawler — and a wrapper-level auto-fixer so `/ui-crawl`'s typical output (~700 contrast + ~300 button-name + ~300 label findings) doesn't translate into 1,000 commits when 5 wrappers can close them all.

**What ships** — two new commands in `templates/packs/ui-ux/commands/`:

- **`/ui-crawl [<scope>] [--smoke] [--filter=<substr>] [--full-matrix]`** — Playwright + axe-core. Logs in once via `auth.setup.ts`, visits every crawlable route in `ai/audits/ui-crawl-inventory.json`, screenshots at 3 breakpoints (375 / 768 / 1440) plus dark mode plus RTL, walks in-page tabs (cap 8), opens up to 3 dialogs / dropdowns per route, runs `wcag2a` / `wcag2aa` / `wcag21aa` axe rules, captures console + page errors + network 4xx/5xx + horizontal-overflow detection per viewport. Severity scoring per route (load-fail 100, page-error 20, axe-critical 8, dialog-open-fail 6, etc.) → ranked `ai/audits/ui-crawl-findings.md` + machine-readable `.json`. Detect-only.
- **`/ui-crawl-fix [<class>] [--dry-run] [--safe-only] [--verify]`** — consumes the findings JSON and patches at the **wrapper level** (`FormField`, `CrudActions`, `TableActions`, `BaseModal`, etc.) so one fix cascades through hundreds of call sites. 8-class safe-list: `color-contrast` (token swap in `_variables.scss`), `button-name` (aria-label injection from i18n key), `label` (`for`/`id` wiring), raw `<Dialog>` / `<Dropdown>` / `<MultiSelect>` (swap to project's shared wrappers), `<v-html>` / `dangerouslySetInnerHTML` without sanitize, hardcoded `{ en: '', ar: '' }` translation refs, `<a target="_blank">` missing `rel="noopener noreferrer"`, empty silent `catch {}`. Skips human-judgment bugs (broken triggers, page-load failures, layout overflow, heading skips, 5xx, structural aria mismatches). Inherits closure-verb discipline from `align-discipline.md`: one finding-class = one commit, no new abstractions, behaviour-preservation gate, security findings ship with assertions, re-detect mandatory.

**Differentiation vs siblings**:
- **vs `/ui-sweep`** — `/ui-crawl` is faster (~30–60 min full crawl), broader (every route, not just sampled per phase), machine-readable (JSON for CI consumption); `/ui-sweep` is deeper (visual hierarchy / coverage % / cross-surface consistency / HTML report / visual baselines + drift). Use `/ui-crawl` for pre-release sweeps + recurring CI; `/ui-sweep` for quarterly cadence.
- **vs `/align-recheck`** — `/align-recheck` is structural-only (static-source detection); `/ui-crawl-fix` is browser-driven (axe in real DOM, network probes, dialog-trigger checks).
- **vs `/enhance-ui`** — `/enhance-ui` is single-area visual polish with iterate loop; this is whole-app mechanical detection + bulk fix.

**Stack scope** — frontend stacks only (`PROJECT_KIND in {frontend-*, mobile-web}`). Halts on backend / data / library / CLI.

**Sync chain** (per `feedback_full_sync_chain` discipline):
- `templates/packs/ui-ux/commands/ui-crawl.md` (new)
- `templates/packs/ui-ux/commands/ui-crawl-fix.md` (new)
- `templates/packs/ui-ux/_essentials.md` — rationale row updated (kept out of minimal due to Playwright + axe + scaffold dependency)
- `templates/packs/ui-ux/_topics.md` — two new topic specs with extracts_from + sections + cite_evidence: strict
- `templates/packs/ui-ux/_version.json` — bumped to 1.2.0
- `templates/tool-adapters/_ui-ux-pack-coverage.md` — capability matrix gains a column; per-tool translation rows updated; `{ui-sweep,ui-crawl,ui-crawl-fix,enhance-ui,design-review}` brace-list applied across 6 adapter sections; new responsibility item #6 forbids flattening `/ui-crawl` to "`/ui-sweep --auto-fix`".
- `docs/COMMANDS.md` — UI-UX track table gains 2 rows; new walkthrough section with the paired DETECT → FIX → VERIFY loop.
- `docs/REFERENCE.md` — TOC entry; new section after `/ui-sweep` covering when-to-use-which, auto-fixable safe-list, human-only triage list, output paths, hard rules.
- Downstream: a consumer project's `.claude/commands/{ui-crawl,ui-crawl-fix}.md` already in place (origin); propagated to `.opencode/commands/`, `.cursor/commands/`, `.kimi/skills/{ui-crawl,ui-crawl-fix}/SKILL.md`.

### `/audit` — full-stack engineering audit (new top-level orchestrator)

**Why** — `/optimize` covers architecture / SOLID / clean code / tactical perf, but stops short on security and on a scale-lens (the engineering-principle a heavily-trafficked system actually fails on first). Pre-`/audit`, the user had to chain `/optimize` + `/security-audit` + `/db-audit` + `/perf-audit` + `/design-system` and merge findings by hand — five commands, five plans, no cross-axis ranker, no scale anchor.

**What ships** — **`commands/audit.md`** (new ~360-LOC orchestrator). Sibling to `/migrate` / `/optimize` / `/align` / `/polish` / `/refactor`. Single command:

- **Eight-axis parallel scan in one pass**: architecture, SOLID + clean code, security (`security-auditor` + `auth-reviewer` + `secret-scan` + `deps-audit` + `threat-model`), DB perf (`database-optimizer` + `query-optimizer` + `schema-reviewer`), runtime perf (`performance-optimizer` + `caching-architect` + `n-plus-one-scan`), **scale + resilience** (own 13 scale-lens detectors + `system-architect` + `resilience-reviewer`), infra/capacity (`infra-architect` + `k8s-reviewer`), observability (`observability-reviewer` + `telemetry-architect`).
- **Differentiation vs `/optimize`**: 13 scale-lens detectors — hot-path scan, fan-out depth, sync HTTP in request path, single-instance bottleneck, lock contention, queue back-pressure, write amplification, tenant blast radius, capacity headroom, SLO delta, idempotency gaps, statelessness violations, cold-start cost. None of these are in `/optimize`'s detector set.
- **Cross-axis ranker** — orders findings by `impact-at-target-scale × blast-radius × fix-cost`, NOT by axis. P0 scale-blockers → P1 security/correctness → P2 high-leverage scale fixes → P3 architectural foundations → P4 tactical cleanup.
- **Scale anchors**: `--target-rps=<N>` and `--target-p95=<ms>` flags drive ranking. Defaults: 2× current measured RPS (from observability) OR 100 RPS / 200ms.
- **Plan + execute**: writes `ai/audit/plan.md`; executes in tier order. P0/P1 ship with regression tests in same commit. P2 ships with measured before/after. `--plan-only` short-circuits before execute.
- **Multi-day workflow** — `ai/audit/progress.md` matches the `/migrate /optimize /align /polish` pattern. Same common flags (`--status`, `--resume`, `--re-audit`, `--refresh`, `--restart`, `--ignore-ledger`, `--max-parallel`, `--exclude`, `--surface-blockers`).
- **Ends with paste-ready next steps** per `actionable-next-steps.md` snippet contract — deferrals route to `/optimize`, `/security-audit`, `/db-audit`, `/k8s-generate`, `/add-metrics`, `/refactor`, etc.
- **Validator** `validate-audit-artifacts.sh` is **planned**: P0 findings must cite a failure mode at target RPS; P0/P1/P2 findings must cite `<file:line>` + measured-or-estimated impact; rejects hand-waves (`etc.`, `would be slow`, `at scale this is bad`).

**Stack-agnostic by construction** (added 2026-05-08, same release):
- Stack list expanded in frontmatter + intro to enumerate every common backend (Node / TS / Python / Ruby / PHP / Java / Kotlin / Scala / C# / F# / Go / Rust / Elixir / Erlang / Crystal / Haskell / OCaml / Swift), frontend (Vue / Nuxt / React / Next / Remix / Svelte / SvelteKit / Solid / Qwik / Astro / Angular / Lit / Stencil / Preact / vanilla), mobile (Swift / SwiftUI / UIKit / Kotlin / Compose / RN / Flutter / Expo / Capacitor / .NET MAUI / KMP), data layer (relational / document / k-v / graph / search / time-series / warehouse / pipelines / streaming), CLI / library / SDK, serverless / edge, monorepo / polyglot.
- **Stack-conditional detector matrix** (13 axes × 6 stack shapes) added to `commands/audit.md`. Each scale-lens axis has a concrete fingerprint per `PROJECT_KIND` — backend (`every endpoint × RPS × cost`), frontend (`every route mount × visit-rate × LCP cost`), mobile (`every screen × open-rate × jank cost`), CLI / library / SDK (`every entry-point × invoke-rate × wallclock`), serverless (`every handler × invoke-rate × billed-ms`), data pipeline (`every step × per-batch rows × stage time`). The detector logic is universal; the fingerprint adapts. Multi-tenant axis (#8) is the only axis gated on a tenancy anchor.
- **Stack-appropriate target flags** — `--target-rps` (backend/serverless/pipeline), `--target-p95` (backend), `--target-vitals=fcp:N,lcp:N,tti:N,inp:N,cls:N` (frontend), `--target-cold-start` (serverless/mobile), `--target-startup` (CLI/library), `--target-bundle` (frontend/mobile). In polyglot monorepos, each `PROJECT_KIND` subtree picks up the flags that apply; non-applicable flags are ignored for that subtree.
- **Polyglot monorepo handling** — per-subtree PROJECT_KIND drives axis routing; cross-`PROJECT_KIND` fixes (e.g., backend idempotency key + frontend retry handler) bundle into one plan row.
- **Three load-bearing claims documented**: (1) detectors are shape-based not name-based, (2) specialist agents are themselves stack-agnostic, (3) no hard-coded language tokens — agent reads idioms from `_extracted-idioms.md` per project.
- Output examples added: backend (Laravel SaaS), frontend (Vue 3 storefront), **mobile (React Native)**, **serverless (AWS Lambda)**, **CLI / SDK (TypeScript)**, **polyglot monorepo (Next.js + NestJS + Python ETL)**.

**Sync chain** (per `feedback_full_sync_chain` discipline):
- `commands/audit.md` (new + stack-agnostic expansion)
- `docs/COMMANDS.md` — TOC, glance table, dedicated `## /audit` section (with stack matrix link + stack-appropriate flag block), multi-day workflow paragraph, common-flag block.
- `docs/REFERENCE.md` — "The 5 simple commands" section + flag table; row expanded with stack-conditional detector matrix description.
- `templates/tool-adapters/_orchestration-sync.md` — purpose line, validator table (planned), hook globs, `/refactor` callout.
- `templates/tool-adapters/_registry.md` — Simple-surface row + rule-only-tool fallback note.
- `templates/tool-adapters/{12 adapters}/adapter.md` — Audit pack bullet inserted after Align bullet; orchestrator list includes `/audit` in the Actionable next steps universal contract.
- `commands/do.md` — intent → routing table + bottom command list.
- `README.md` — top-level table (with stack list + flag list) + simple-surface count.
- Global `~/.claude/commands/audit.md` (symlink) + `~/.kimi/skills/audit/SKILL.md` (auto-generated).
- Downstream projects: the consumer projects each got `audit.md` propagated to `.claude/commands/`, `.opencode/commands/`, `.cursor/commands/`, and Kimi skill wrapper at `.kimi/skills/audit/SKILL.md`.
- `CHANGELOG.md` — this entry.

**Distinct from siblings** — `/optimize` (no security, no scale lens), `/security-audit` (security-only), `/db-audit` (DB-only), `/perf-audit` (runtime perf only), `/design-system` (design-time only, not codebase scan). `/audit` is the simple-surface alternative that fans out and cross-ranks.

### `apply-adapter-sync.sh` normalizes agent `tools:` frontmatter for OpenCode

**Root cause** — Claude Code accepts agent frontmatter `tools:` as a comma-separated string (`tools: Bash, Read, Grep, Glob`), but OpenCode's schema requires a YAML record (`tools:\n  bash: true\n  read: true`). `sync_opencode()` did a verbatim 1:1 copy of `.claude/agents/<name>.md` → `.opencode/agents/<name>.md`. When a project's agent had been customized with the Claude string form (e.g. via `/setup-project --refine`), OpenCode refused to load: `Configuration is invalid… Invalid input: expected record, received string tools`. Hit a downstream project (May 2026) with `endpoint-tester.md`.

**Fix** — new helper `opencode_normalize_agent_tools()` runs after each agent copy in `sync_opencode()`:
- Detects string-form `tools:` lines inside the frontmatter (regex anchored to `fm==1` block + `^tools:[[:space:]]*[A-Za-z]` — won't match record-form, where the same line ends in whitespace).
- Splits values by `,`, trims, lowercases each, emits as a YAML record (`<name>: true` per line).
- Idempotent — second run on already-converted file is a no-op (detection short-circuits).
- Frontmatter-only — body markdown is never touched.

**Self-test verified** — converted `endpoint-tester.md` (Bash, Read, Grep, Glob) cleanly; second run no-op; OpenCode now loads.

### `apply-adapter-sync.sh` preserves project-specific blocks across all adapters

**Root cause** — `apply-anchors.sh` injects `<!-- project-specific:start --> ... <!-- project-specific:end -->` blocks into `.claude/{commands,agents,skills,rules}/`. `apply-adapter-sync.sh` then propagates `.claude/<file>` → adapter-native paths (`.cursor/commands/<file>`, `.opencode/commands/<file>`, `.qwen/commands/<file>`, `.github/agents/<name>.agent.md`, etc.). On REFRESH (overwrite), the old `sync_file()` did `cp "$src" "$dst"` blindly — wiping any project-specific block the destination had accumulated. This bit a downstream project (May 2026) when ~38 adapter files lost their blocks.

**Fix** — single chokepoint, scales to all 12 adapters automatically:

- **`extract_project_specific_block()`** (new helper) — `awk` extracts the block from a file when markers appear on their own line (real injected block); ignores prose mentions of the marker text inside backticks (safe against false positives).
- **`reinject_project_specific_block()`** (new helper) — re-injects extracted block at the canonical insertion point (after frontmatter / after first H1 / before first H2). No-ops if destination already carries a real block (avoids double-injection). Block passed via temp file because `awk -v` can't carry newlines.
- **`sync_file()`** (modified) — on REFRESH path: extract dst block to temp file, then `cp src dst`, then re-inject. NO-OP path and ADD path unchanged. Single line of net new behavior, single chokepoint, automatically protects every adapter (`.cursor/`, `.opencode/`, `.qwen/`, `.kimi/`, `.github/`, `.clinerules/`, `.windsurf/`, `.continue/`, plus future ones).

**Why this is the right place to fix it** — `apply-adapter-sync.sh` is the one script that copies `.claude/` → other adapters. Fixing here means we don't have to enumerate adapter folders in `apply-anchors.sh` (Option A would have hardcoded 12 paths and broken silently when adapters are added). Fixing the propagation chokepoint covers all adapters present and future with zero per-adapter mapping.

**Self-test verified** — clobbered `.opencode/commands/draft-phase-adrs.md` (lost block + lost project content), ran `apply-adapter-sync.sh --apply --adapters=opencode`, block + content restored cleanly. End-to-end on a real adapter file.

### Migration plan completeness — 3 system improvements

**Root cause** — observed in May 2026: a downstream project ran `/migration-scan` + `/migration-plan` and got incomplete output. The LLM that produced the plan skipped (a) heavy-tier promoter rows for auth/payment/order/cart/security (b) a cross-cutting audit dimensions preamble (tenant-isolation, cache namespacing, translation parity) (c) the `## Actionable next steps` section (the contract was new) (d) ~5 V1 directories without `.module.ts` markers were silently dropped from the ledger. Commands didn't fail; they just produced silently incomplete output.

**Fix** — three system improvements making this class of drift mechanically impossible going forward:

- **`templates/packs/migration/commands/migration-scan.md`** — added "Backend / API dir-walk completeness gate" subsection in Phase 2. For `PROJECT_KIND in {backend-*, api-other}`, scan MUST `find $v1_root -type d` recursively, filter to dirs with source files, and produce `dir_walk_total: N; mapped_to_rows: M; umbrella_excluded: K; dead_excluded: L; N == M + K + L` count assertion in scan-report. Halts when unmapped V1 dirs exist (catches the "module-marker filter missed alt-shape dirs" failure).

- **`templates/packs/migration/commands/migration-plan.md`** — restructured Phase 4 output template to require three load-bearing sections BEFORE Phase 1: (1) "Cross-cutting audit dimensions" preamble (tenant-isolation gate, cache-key namespacing, translation parity, naming-boundary integrity, audit/soft-delete columns, concurrency primitive parity, error envelope shape — stack-conditional), (2) "Heavy-tier promoter rollup" pre-flagging every auth / payment / order / cart / subscription / financial-transaction / saved-card / security / s2s / cron-write-path / multi-tenant-blast-radius row with `tier: heavy` so reviewer-approval engages, (3) `## Actionable next steps` per `templates/snippets/actionable-next-steps.md`. Phase 6 validate step expanded with foundation-completeness check (Phase 1 must mention ≥2 of: tenant-context, cache, error-envelope, audit-fields, concurrency, locale primitives).

- **`scripts/validate-migration-artifacts.sh`** — new `check_plan_completeness` function called against `ai/migration/plan.md`. Halts the gate when any of the 3 required sections is missing OR when Phase 1 foundation language references fewer than 2 of 6 core primitives. Self-tested 3 cases (good / missing-rollup-thin-foundation / missing-actionable) — all expected pass/fail outcomes confirmed.

**Why this is the right fix** — the migration system itself wasn't broken; the LLM running the commands had no mechanical gate forcing the output shape. Now the gate is mechanical: validators reject incomplete plans BEFORE `/migration-fast` fires, so the LLM is force-prompted to backfill the missing sections instead of advancing into per-feature audits with a thin plan. Same anti-Trusted-Summary discipline as the other halt-checks in the validator (`check_section_0_evidence`, `check_inventory_primitives_match`, etc.).

**Bug fix during implementation** — caught my own regex bug via unit test: `\|` inside double-quoted bash strings becomes literal pipe under `grep -E`, breaking OR matching. Fixed before sync.

### Bug fix — apply-anchors.sh leaves stale `<extracted-from-codebase>` placeholders

**Root cause** — three rule source files (`migration-discipline.md`, `concurrency-discipline.md`, `align-discipline.md`) shipped with an upstream **instructional blockquote** (`> Project-specific block — Phase 4.6 fills this in...`) full of `<extracted-from-codebase>` placeholders, plus a downstream `<!-- project-specific:start --> ... <!-- project-specific:end -->` marker block. `scripts/apply-anchors.sh` correctly populated the marker block but did not remove the upstream blockquote, so the placeholders survived into every project that ran `/setup-project --refresh`.

**Fix**
- **Source rules cleaned** — `templates/packs/{migration,backend,align}/rules/*-discipline.md` (+ matching `_examples/*.md`). Replaced the obsolete blockquote + 6-line placeholder list with a 1-line pointer at the canonical marker block (and `_v2-anchors.md` for migration).
- **`scripts/apply-anchors.sh`** — added `scrub_upstream_placeholder_blockquote()` safety-net function called per-file after `inject_block`. Mechanically removes any leftover blockquote that both starts with `> **Project-specific block** ... Phase 4.6` AND contains `<extracted-from-codebase>` — touches user content only when both fingerprints match (no false positives).

**Why this matters** — the placeholder text was confusing to any tool reading the rule top-to-bottom (Aider / Codex / Gemini in rule-only mode would see `<extracted-from-codebase>` first and misinterpret it as a missing extraction). Now the rule body either has no blockquote at all (source files updated) OR the scrub function removes it (existing project files re-anchored on next refresh).

### Universal "Actionable next steps" report contract

**Added**
- **`templates/snippets/actionable-next-steps.md`** (new) — canonical contract every report-producing command (`/optimize`, `/polish`, `/align`, `/migrate`, `/refactor`) follows. Every `final-report.md` MUST end with a `## Actionable next steps` section: comment line (WHAT + WHY + scope) + exact paste-ready command + sorted by leverage. Closes the dead-end-deferral failure mode where reports list "deferred items" with no routing.
- **`check_actionable_next_steps`** function added to all 5 validators (`validate-{optimize,polish,align,refactor,migration}-artifacts.sh`). Halts when the section is missing, when commands are outside a bash fence (not paste-ready), or when a `/<command>` line lacks a concrete path / `--scope=<path>` (i.e., hand-wave like `/refactor god files`). Migration accepts ledger-row tokens (`F<NNN>`) in addition to paths.
- **Per-command flag mapping** in the snippet — names the closure-verb vocabulary each command's actionable lines should cite via `--focus=<verb>` (`refactoring-sweep` 10 verbs for `/refactor`; `ui-design-sweep` 18 verbs for `/polish` frontend; `api-consistency-audit` for `/polish` backend; etc.).

**Changed**
- **`commands/optimize.md`** + **`commands/polish.md`** + **`commands/align.md`** + **`commands/migrate.md`** + **`commands/refactor.md`** — each gained a "## Final report contract" section pointing at the snippet, plus a "Final report MUST end with paste-ready next steps" rule under Hard rules.

**Why this matters** — without this contract, `/optimize` reports list "275 inline styles deferred" / "5 god files deferred" with no routing; users (and other tools) must manually translate deferrals into the next command. With it, the report ends with paste-ready commands like `/polish src/modules/inventory/` and `/refactor src/modules/orders/pages/OrdersListPage.vue --focus=extract-method` — direct user agency, no translation step.

### `/polish` frontend specialist — `ui-design-sweep` skill

**Added**
- **`templates/packs/ui-ux/skills/ui-design-sweep.md`** (new, ~340 LOC) — closed 18-verb closure vocabulary for the frontend half of `/polish`. Sibling to `refactoring-sweep` (code-quality), `api-consistency-audit` (backend), and `schema-consistency-audit` (data). Per-verb fingerprint + procedure + verify + WCAG / iOS HIG / Material / Refactoring UI citation. The 18 verbs: `consolidate-tokens`, `extract-token`, `unify-component`, `extract-pattern`, `normalize-hierarchy`, `apply-type-scale`, `tighten-rhythm`, `simplify-density`, `wire-empty-state`, `wire-loading-state`, `wire-error-state`, `lift-contrast`, `align-focus-ring`, `unify-iconography`, `normalize-motion`, `expand-tap-target`, `unify-cta-placement`, `clarify-affordance`, `normalize-surface`.
- **`templates/packs/ui-ux/rules/ui-principles.md`** — added "Axis catalog" section: 16 axes (tokens / wrappers / patterns / hierarchy / type-scale / rhythm / density / states / contrast / focus / iconography / motion / tap-target / cta / affordance / surface), each with heuristic + the closure verbs that operate on it. The skill cites this catalog per verb.
- **`scripts/validate-polish-artifacts.sh`** — new `check_frontend_verb_vocabulary` function rejects any `closure_verb:` outside the closed 18-verb set in `ai/polish/ledger.md` or `_visual-decisions.md`. Mirrors how `validate-refactor-artifacts.sh` enforces refactoring-sweep's 10 verbs.
- **`templates/packs/ui-ux/_essentials.md`** — `ui-design-sweep` added to the skills minimal-mode list (the closed-verb spec is essential, not optional).
- **`templates/packs/ui-ux/_topics.md`** — `ui-design-sweep` topic spec added with extraction sources + sections.
- **`templates/packs/ui-ux/_version.json`** — bumped `1.0.0 → 1.1.0` with summary.

**Changed**
- **`commands/polish.md` § Frontend (`frontend-*`)** — replaced ad-hoc detector / verb comma-list with reference to `ui-design-sweep`'s closed vocabulary; lists the 18 verbs by axis cluster.
- **`templates/packs/ui-ux/commands/ui-sweep.md`** — pruned the in-file verb table (was 12 verbs, half overlapping with polish's list); replaced with detector→verb mapping table that cross-references the canonical `ui-design-sweep.md` spec.
- **`docs/COMMANDS.md`** + **`docs/REFERENCE.md`** — `/polish` row references the 18-verb vocabulary + validator gate.
- **`templates/tool-adapters/_polish-pack-coverage.md`** — stack-conditional table now lists `ui-design-sweep` as the frontend closure-verb spec; new "Frontend-only — `check_frontend_verb_vocabulary`" validator-gate section enumerates the 18-verb set.
- **`templates/tool-adapters/_ui-ux-pack-coverage.md`** — `ui-design-sweep` added as a critical skill; capability table extended with `ui-design-sweep` column for all 12 tools (Kimi + Qwen rows added too).
- **All 12 `templates/tool-adapters/<tool>/adapter.md`** — Polish bullet extended with "frontend rows additionally gated by **`check_frontend_verb_vocabulary`** against the closed 18-verb **`ui-design-sweep`** set". Verb preserved per adapter (Include / Document / Add / Run / Also install / Shell CI should run / installs).
- **Downstream project propagation** — projects with the prior ui-ux pack already installed pick up the new skill via `/setup-project --refresh`: `ui-principles.md` gains the Axis catalog section; `skills/ui-design-sweep.md` is copied; `commands/polish.md` + `commands/ui-sweep.md` are re-rendered to reference the new skill. Project-specific marker blocks (`<!-- project-specific:start -->` / `<!-- project-specific:end -->`) are preserved by the SHA-256 hash check in the refresh routine.

### Adapter coverage — `/polish` + `/align`

**Added**
- **`templates/tool-adapters/_polish-pack-coverage.md`** (new) — capability mapping, stack-conditional evidence routing (`PROJECT_KIND` → `_visual-decisions.md` / `_api-decisions.md` / `_schema-decisions.md` / `_platform-decisions.md`), validator + `polish-parallel.sh` + `parallel-fan-out.sh --ledger=ai/polish/ledger.md` bundle.
- **Polish pack — companion scripts (2026-05)** bullet on all **12** `templates/tool-adapters/*/adapter.md` (verb preserved per adapter: Include / Document / Add / Run / Also install / Shell CI should run).
- **Align pack — companion scripts (2026-05)** bullet on all **12** `templates/tool-adapters/*/adapter.md` (closes prior gap — `_align-pack-coverage.md` shipped, validator existed, but no per-adapter bullet propagated).
- **`templates/tool-adapters/qwen/adapter.md`** — `_polish-pack-coverage.md` added to the Pack-coverage-docs cross-reference list.

### `/refactor` command

**Added**
- **`commands/refactor.md`** — Simple-surface targeted refactor (behaviour-preserving; `refactoring-sweep` verbs only); progress **`ai/refactor/`**, validator **`scripts/validate-refactor-artifacts.sh`** (`--self-test`).
- **Pack overlays** — `templates/packs/{code-quality,backend,frontend,mobile}/commands/refactor.md` + **`_examples/refactor.md`** per pack.
- **`templates/tool-adapters/_refactor-pack-coverage.md`** — adapter expectations; companion-script bullet on all **12** `templates/tool-adapters/*/adapter.md`.
- **`templates/tool-adapters/_registry.md`** — **12** top-level `commands/` entries; **`/refactor`** listed with simple-surface group.
- **`commands/do.md`** — routes narrow “refactor / extract / rename … + specific target” to **`/refactor`**; broad quality sweep stays **`/optimize`**.
- **`scripts/audit-setup.sh`** — **C2i**: `validate-refactor-artifacts.sh --self-test`.
- **Docs** — `README.md`, `docs/COMMANDS.md`, `docs/REFERENCE.md`.

### Final review fixes

**Changed**
- **`scripts/lint-tool-parity.sh`** — Phase 4.8.0 contract scan reads **`commands/setup-project-adapters.md`** (M2 split); **`parity_label_for`** adds **Kimi** / **Qwen**.
- **`commands/setup-project-adapters.md`** — Phase 4.8.0 table rows for **kimi** and **qwen** (native paths per `_registry.md` + adapters).
- **`templates/repo-baseline/ai/references/tool-parity.md`** — **Kimi Code** and **Qwen Code** columns (capabilities aligned with registry; Hooks row lifecycle parity **❌** for both).
- **`README.md`**, **`docs/setup-project-cheatsheet.md`** — track count **17 → 18**; **`align`** in the catalog list.
- **`~/.claude/` sync** — `scripts/sync-to-global.sh --apply` for missing symlinks (`templates/snippets`, `audit-command-dry.sh`, `audit-stack-leakage.sh`, `migration-reachability.sh`).

### Command DRY + SOLID single-source-of-truth

**Changed / Added**
- **`templates/governance/core-discipline.md`** — single pointer to SOLID + clean-code rules (`align-discipline`, `engineering-principles`, `quality-principles`).
- **`templates/snippets/`** — `phase-3-always-reads.md`, `hand-wave-grep.md`, `intent-gate-skeleton.md`, `instrumentation-parity.md` (canonical reusable blocks with front matter).
- **`templates/canonical-command-template.md`** — Phase 3 references snippets + `core-discipline.md` instead of inlining the ALWAYS list; **Reusable snippets** subsection.
- **Dedupe pass** — `db-audit`, `migration-review`, `add-telemetry` / `add-metrics` / `add-tracing`, baseline + backend `fix-bug` intent gate, `commands/optimize.md`; bulk Phase 3 ALWAYS → snippet link across pack commands that still inlined all seven paths.
- **Code-writing commands** — Phase 3 (or equivalent) **MUST read** `core-discipline.md` on `add-feature`, `add-component`, `add-crud-page`, `add-endpoint`, `fix-bug`, `align-recheck`, `commands/{optimize,align,polish}.md`, `refactorer` agent.
- **`scripts/audit-command-dry.sh`** — mechanical lint for duplicated SOLID prose / full Phase 3 paste / hand-wave grep; **`scripts/audit-setup.sh`** invokes it as **C2g**.
- **Docs** — `docs/REFERENCE.md`, `docs/COMMANDS.md`, this changelog.
- **Tool adapters** — `templates/tool-adapters/_template-author-scripts.md` (C2f/C2g + canonical pointers); README + `_registry.md` + `_discipline-enforcement.md` + `claude-code` / `cursor` adapter cross-references.
- **Setup-project link hygiene** — `templates/repo-baseline/.claude/templates/{snippets,governance}/` ships canonical snippet + `core-discipline.md` into targets; `apply-study-decisions.sh` rewrites `../../../snippets/` and `../../../governance/` → `../templates/...` when copying pack **commands** and **agents** so links work under `.claude/` (baseline `fix-bug.md` uses `../templates/` links directly).

### enhance-ui DRY fix — design-system-tier scope detection

**Changed / Added**
- **`templates/packs/ui-ux/commands/enhance-ui.md`** — Phase **1.5 Surface scope detection**: tiers `token` · `wrapper-variant` · `wrapper-extract` · `leaf-local`; duplicate call-site map; `$CONSUMER_ROUTES` for multi-route screenshots; cleanup includes **`duplicated-surface-styles`**. New flags: `--scope`, `--auto-extract`, `--dry-detect`. Hard rule: never repeat scoped iterate on ≥2 leaves for one shared affordance.
- **`templates/packs/ui-ux/skills/design-iterate.md`** — **`$SCOPE_TIER`** + **`$CONSUMER_ROUTES`**; per-tier edit surfaces; template/script locked for `leaf-local`; wrapper/token tiers with consumer screenshots.
- **`templates/packs/align/rules/align-discipline.md`** — UI/UX subclass **duplicated surface styles** → closure verb **`extract-to-shared`**.
- **`templates/packs/align/commands/align-recheck.md`** — `--class` example lists `duplicated-surface-styles`.
- **`docs/COMMANDS.md`** — `/enhance-ui` row documents DRY tiers and flags.

### Stack-agnostic language sweep

**Changed / Added**
- **`templates/rule-7-phase-4-6-file-adaptation.md`** — documented `<TBD: …>` vocabulary (tab primitive, router file, store, form helpers, hooks) + optional **STACK-AGNOSTIC** banner; Phase 4.6 substitution contract.
- **`scripts/apply-anchors.sh`** — per-file anchor block includes **Stack placeholders pending** when `<TBD:…>` tokens remain in the injected artifact (counted before injection).
- **`templates/packs/learning/skills/apply-pack-adaptation.md`** — Phase 4.6-DEEP section maps each `<TBD:…>` family to `_extracted-codebase.md` / `_extracted-idioms.md` reads.
- **`scripts/audit-stack-leakage.sh`** (new) — mechanical lint: universal docs must show multi-stack diversity or placeholders; pack-level files warn when tokens lack sibling stacks in ±5 lines. Exit 1 on FAIL.
- **`scripts/audit-setup.sh`** — invokes `audit-stack-leakage.sh` against the template pack source repo (C2f).
- **Docs** — `docs/REFERENCE.md` validator row; universal commands + templates swept for Vue-only / React-only leakage (notably `scaffold-project`, `migrate`, `appendices`, code-quality agents).
- **Frontend pack** — `templates/packs/frontend/rules/migration-frontend.md` Layer-A-Only Scan row uses `<TBD: …>` + primitive-table cross-reference; translation anti-pattern lists Vue / React / Angular / Svelte cues.

### Migration cycle accuracy — validator + tooling hardening

**Changed / Added**
- **`scripts/validate-migration-artifacts.sh`** — Section 0 wired into `validate_feature`; trivial-tier primitive gate fixed; `mixed` `project_kind`; strict corpus / gap-marker checks; reachability + cutover-evidence + tolerance/scope hooks; forms-bearing aggregation; backend-only bypass for primitives.
- **`scripts/migration-doctor.sh`** — Cross-repo deps + stale audits affect exit code; YAML/fenced ledger parsing aligned with canonical ledger shape.
- **`scripts/migrate-parallel.sh`** — Row discovery aligned with `## <id>` + `state:`/`status:` blocks.
- **`scripts/parallel-fan-out.sh`** — Optional `LEDGER_LOCK` flock around worker ledger writes.
- **`scripts/migration-detect-existing.sh`** — `v2_root` from `_v2-anchors.md`; broader scan roots / patterns.
- **`scripts/migration-reachability.sh`** (new) — 6-axis reachability template + `--lint`.
- **Docs / schema** — `mixed` in `_v2-anchors-schema.md`; tier default narrative unified (trivial until audit); `commands/migrate.md` recovery flags; example `cutover-evidence-stage.json`.
- **Tool adapters** — `_migration-pack-coverage.md` documents the **full** `scripts/` bundle (validator + doctor + reachability + detect-existing + parallel flock); `_discipline-enforcement.md` lists cutover + reachability paths; `_registry.md` notes flock / ledger parsing; every `templates/tool-adapters/*/adapter.md` cross-references the companion-script contract.

### Optimize cycle accuracy — validator + tooling hardening

**Changed / Added**
- **`scripts/validate-optimize-artifacts.sh`** — Phase 0 non-empty blocks, per-`### F-A-*` citations, oracle presence + `--strict` idioms reference, hand-waves, optional ledger parsing (`id:` fenced YAML), terminal `gaps_in == gaps_closed`, structural net-lines / functional idiom heuristic, findings-dir hand-waves.
- **`scripts/optimize-parallel.sh`** — Canonical **`id:`** + fenced-block ledger picker (matches migrate-parallel); forwards **`--ledger`** to `parallel-fan-out.sh`.
- **`scripts/parallel-fan-out.sh`** — **`--ledger=<path>`** sets the flock target (CLI overrides default `ai/migration/ledger.md`).
- **`scripts/migrate-parallel.sh`**, **`align-parallel.sh`**, **`polish-parallel.sh`**, **`audit-parallel.sh`** — Pass **`--ledger`** through to the fan-out engine.
- **`templates/tool-adapters/_optimize-pack-coverage.md`** (new) + optimize companion-script bullets on every `templates/tool-adapters/*/adapter.md`.
- **Docs** — `docs/REFERENCE.md` (validator truth table + `--ledger`); `templates/tool-adapters/_discipline-enforcement.md` (validator scope caveat); `commands/optimize.md` (mechanical vs agent-side tags).

### M21 — Decisions-first batch flow for migration pack

User pain point: "running /port-feature per row takes very long and I need to keep my eye on the CLI." Per-feature interactive ports re-prompt the user for the same cross-cutting decisions (RBAC slug renames, payload shape changes, `is_active` defaults) once per affected feature. M21 adds a **decisions-first batch flow** that decouples decisions from execution.

#### Added
- **`/draft-phase-adrs <N>`** (new command) — Reads `phase-<N>.md` audit summary + per-feature audits, drafts one ADR per P0 + cross-cutting decision in `ai/decisions/`. Each ADR ships as `Status: proposed`; user reviews + flips to `accepted` in one focus session. Cross-cutting decisions get a single ADR covering ≥2 features (instead of N micro-decisions across N port runs).
- **Index doc** `ai/decisions/_phase-<N>-decisions.md` — single managed-block index per phase listing every drafted ADR + cross-repo coordination items + sign-off checklist.

#### Changed
- **`/port-feature`** — added `--unattended` flag. When set, the command reads accepted ADRs as pre-approved decisions and skips the matching halts (e.g., contract review, plan slicing, intentional-break authoring). HALTS preserved for: new ambiguities not covered by an ADR, path violations, parity-auditor verdicts, cutover stage advance.
- **`/migration-phase <N>`** — added `--chain` flag. After `/draft-phase-adrs` produces ADRs the user accepts, `--chain` runs `/port-feature <id> --unattended` per feature in dependency order, aggregates halts at end-of-phase, and auto-invokes `/migration-gate <N>`. New `--stop-on-halt` (default) and `--no-stop-on-halt` modifiers. Mutually exclusive with `--audit-only`.
- **`docs/COMMANDS.md`** — Suite A migration table updated with `/draft-phase-adrs` row + new "batch workflow" example next to the interactive workflow.

#### Why
Empirical: Phase 7 + Phase 8 audits (<frontend-v2>, 21 features total) surfaced the same RBAC permission-slug renames recurring across 4–8 features per phase. Per-row interactive `/port-feature` would require deciding the rename policy 4–8 times. Batching cuts that supervision cost ~30% per phase. The pattern is exactly Phase 2 of any phased migration plan ("Pre-port decisions") — already built into `/migration-plan`'s output, but skipped when teams jump from `--audit-only` to per-row porting. M21 makes Phase 2 first-class with its own command + the unattended wiring.

#### Compatibility
- **Backward compatible.** Default `/migration-phase <N>` and `/port-feature <id>` invocations unchanged. `--chain` and `--unattended` are opt-in.
- **No new artifacts in the discipline rule.** `migration-discipline.md`'s 9-section contract, 10-halt audit, parity tests, perf-decisions, rollback runbooks all unchanged. The new command + flags are about *when* the user makes intentional-break decisions, not *what* the discipline requires.

#### Files touched
- `templates/packs/migration/commands/draft-phase-adrs.md` (new)
- `templates/packs/migration/commands/port-feature.md` (added Flags + Unattended-mode sections)
- `templates/packs/migration/commands/migration-phase.md` (added flags + Workflow modes table + Chain mode section)
- `docs/COMMANDS.md` (Suite A table + batch workflow example)

## [2.16.0] — 2026-04-28

### M20 — Fill remaining pack gaps (19 new artifacts across 5 packs)

User: "fix the gaps." M20 closes coverage in security / performance / observability / infrastructure / distributed-systems.

#### Added (per pack)
- **security** (3 commands): secret-scan, threat-model, dependency-vuln-check
- **performance** (4): commands profile-perf + bundle-perf; agent caching-architect; pattern lazy-loading
- **observability** (4): commands add-tracing + add-metrics + alert-design; skill slo-audit
- **infrastructure** (5): commands audit-iam + cost-audit + provision-tier; skill tf-plan-review; pattern multi-region
- **distributed-systems** (4): commands add-saga + add-event-handler + audit-distributed-tx; skill dlq-replay

#### Verified
- audit-template-quality: 0 thin / 0 non-7-phase / 0 no-preflight / 0 no-output / 0 thin (any kind). Every M20 file at full canonical depth.
- smoke-test: 8/8 pass; 0 fail / 0 warn.
- verify-sync: 57 ok / 0 drift.

#### State after M20
17 packs; all with ≥2 commands except ui-ux (1 command + 3 audit skills). No empty packs. Coverage spans:
- Web (backend + frontend)
- Mobile
- Code-quality / testing / refactoring
- Database (incl. migrations)
- Security (incl. threat modeling + secret scanning + dep vuln)
- Performance (perf + bundle + caching + lazy-load)
- Observability (tracing + metrics + alerts + SLO)
- Infrastructure (provisioning + IAM + cost + tf-review + multi-region)
- Distributed systems (sagas + events + DLQ + idempotency)
- Business completeness (cycles + funnel + coverage)
- UI-UX (design tokens + a11y + motion)
- Documentation, devops, learning, migration

The pack-template content is the deep knowledge center the user asked for. The agent's job is honoring the M11→M17 contracts so that content lands in target projects.

## [2.15.0] — 2026-04-28

### M19 — Mobile / business / ui-ux pack expansion (17 new artifacts)

User asked for a deep knowledge center, no stubs. M19 fills the largest coverage gaps.

#### Added — mobile pack (10 new; was 2 → now 12)
- commands: `add-screen`, `add-feature`, `optimize-bundle`
- agents: `app-store-reviewer`
- skills: `bundle-analyze`, `native-bridge-audit`
- patterns: `offline-sync`, `native-storage`, `deep-linking`

#### Added — business pack (4 new; was 5 → now 9)
- rule: `business-completeness`
- skills: `audit-funnel-completion`, `check-business-coverage`
- pattern: `missing-counterparts`

#### Added — ui-ux pack (3 new; was 11 → now 14)
- skills: `design-token-audit`, `motion-audit`, `a11y-quick-check`

#### Pack inventory after M19
| Pack | Before | After |
|------|--------|-------|
| mobile | 2 | 12 |
| business | 5 | 9 |
| ui-ux | 11 | 14 |

#### Verified
- audit-template-quality: 0 thin / 0 non-7-phase / 0 no-preflight / 0 no-output / 0 thin (any kind).
- smoke-test: 8/8 pass; 0 fail / 0 warn.
- verify-sync: 57 ok / 0 drift.

#### Honest scope
M19 fills the largest gaps. distributed-systems / infrastructure / observability / performance / security still have 1-2 commands each — M20+ candidates. Each new artifact is 100-300 lines of engineering content.

## [2.14.0] — 2026-04-28

### M18 — Template content audit + frontend `/add-feature` parity

User asked for review of ALL templates. Real audit + concrete fix.

#### Audit results (71 commands, 70 agents, 43 skills, 34 rules, 53 patterns)
- Thin commands: 0
- Non-7-phase commands: 0 (read-only exceptions honored)
- Thin / no-preflight / no-output agents: 0
- Thin skills / rules / patterns: 0

**Total: 0 content-quality issues.** Pack templates are clean.

#### Diagnosis: the 57-line stub
The user's `add-feature.md` at 57 lines in <frontend-v2> was NOT a pack issue. The pack source is 301 lines, well-formed. The 57-line file was an **agent-authored stub from a prior buggy run** — exactly the bug class M11/M15/M16/M17 closes. M15's `study-existing.sh` correctly flags it as `REPLACE-OR-ENHANCE` (target 57 / pack 301 = 19%).

#### Real cross-pack gap closed
- **`templates/packs/frontend/commands/add-feature.md`** added (~250 lines). Mirrors backend's depth, uses canonical 7-phase template, dispatches frontend-specific agents (ui-architect / ui-reviewer / accessibility-auditor / i18n-auditor / design-system-guardian), hard rules (one styling system, every string is a key, schema validation at boundary).

#### Added
- `scripts/audit-template-quality.sh` — re-runnable comprehensive audit. Honors documented exceptions (read-only commands skip Phases 5-7).

#### What this means
M15+M16+M17 detect / refuse stubs at the artifact layer. M18 confirms the source content is clean. Together: when the agent honors the M11→M17 contract, refresh produces good output because the templates are quality AND the agent can't ship shortcuts.

#### Honest scope
Audit is mechanical. Doesn't verify semantic quality, version freshness of framework references, or cross-reference resolution. Those are per-file human review.

## [2.13.0] — 2026-04-28

### M17 — Final round: front-loaded contract + composite + auditor + regression

User asked for the final round. M17 closes the four remaining gaps from the M11 → M16 trajectory: prose-rule skipping, no single composite invocation, audit-form Phase 5 still LLM-judged, and no regression test for the whole loop.

#### Added
- `scripts/run-preflight.sh` — composite invocation. Runs all 4 deterministic scripts in order. The orchestrator's hard rule becomes "run THIS one script."
- `scripts/audit-setup.sh` — Phase 5 deterministic auditor. Reads all 4 reports, checks `<TBD>` markers, counts structural recommendations, verifies pack-coverage Missing rows are now present. Exit 1 = REFUSED; exit 0 = safe.

#### Changed — orchestrator front-loaded
- `commands/setup-project.md` opens with **🛑 STEP ZERO — deterministic preflight (M17)**. Before persona, before mandate. Agent reads: run preflight at Phase 0.0; run audit at Phase 5; if audit exits 1 → REFUSED; Phase 4's work plan IS the 4 reports.

#### Changed — smoke test extended
- `smoke-test.sh` check #8: M17 regression. Copies django fixture, runs preflight, verifies 3 reports written, runs audit, verifies it exits 1 (TBDs unfilled = expected). Catches any break in the M11→M17 chain.

#### Closes M11→M16 trajectory
| Gap | Closed by |
|---|---|
| Prose rules skipped under context pressure | M17 front-loaded contract |
| 4 separate scripts → easy to forget one | M17 `run-preflight.sh` composite |
| Phase 5 audit LLM-judged | M17 `audit-setup.sh` deterministic |
| No regression test for the loop | M17 smoke check #8 |

#### Verified
- `smoke-test.sh`: 8/8 pass; 0 fail / 0 warn.
- `verify-sync.sh`: 56 ok / 0 drift.

#### Honest scope
M11 → M17 is mechanical from orchestrator's first instruction to Phase 5's exit code. Remaining LLM-judgment: filling `<TBD>` prose, addressing actionable rows in Phase 4, judging recommendation quality. Bug class reduced from "agent silently skipped the work" to "agent did the work shallowly" — much narrower and easier to spot in review.

## [2.12.0] — 2026-04-28

### M16 — Full codebase analysis + structural recommendations contract

User directive: "the next run — refresh / migration / refine — must prioritize a full codebase analysis. Review the current setup, every individual file, all command/setup/package-level files. Decide on **meaningful, structural improvements — not just minor, isolated changes.**"

M15 covered the artifact layer (.claude/ + ai/). M16 covers the actual codebase (src/, app/, lib/, manifests, configs).

#### Added
- `scripts/deep-codebase-scan.sh <target>` — walks the actual codebase. Mechanical sections (auto-filled):
  - Section 1: file count by language extension
  - Section 2: top-level directory tree
  - Section 3: manifests + framework markers detected (package.json, pyproject.toml, vite.config, next.config, tsconfig, etc.)
  - Section 4: suffix patterns visible (`*.service.ts`, `*.repository.ts`, `*.dto.ts` — counts files matching 30+ architectural suffixes)
  - Section 5: lines of code by language (excluding tests)
  - Section 6: pattern grep — class extenders (TS/JS + Python) → potential base classes with 3+ extenders
  - Section 7: setup-artifact summary (cross-reference for drift detection)

  Then 8 semantic-questions sections (LLM MUST fill — empty = Phase 5 fails):
  - Section 8: module map — top-level features/contexts visible in code
  - Section 9: architecture pattern detected (vs ai/architecture.md declaration)
  - Section 10: top 10 conventions visible — compared to ai/conventions.md
  - Section 11: patterns repeated 3+ times (candidates for ai/patterns/)
  - Section 12: decisions implicit in code (candidates for ADRs)
  - Section 13: drift between rules and code (rules code violates, code patterns not in rules)
  - Section 14: stale references in setup (paths/classes that no longer exist)
  - **Section 15: recommended STRUCTURAL improvements** — minimum 3 on non-trivial codebases. Format requires What / Why / Where / Effort / Risk per item. Explicit "qualifies vs doesn't qualify" examples in the script — minor isolated changes are REJECTED.

  Output: `<target>/.claude/_codebase-scan.md`. Bug fix: `|| true` on grep pipelines so pipefail doesn't kill the script when no matches found.

#### Changed
- **Phase 0.0** now mandates running the 4th script (`deep-codebase-scan.sh`) alongside M15's three. Total: 4 reports the agent must consume.
- **Phase 5 audit C2c** (NEW): 6 must-pass checks for the deep-scan report. Empty section = fail. Less than 3 structural recommendations on a non-trivial codebase = fail. Drift findings unaddressed = fail. Stale references unaddressed = fail.

#### What this changes for the user

Next `/setup-project --refresh / --refine / --enhance` on any codebase:

1. Phase 0.0 runs `deep-codebase-scan.sh` → mechanical sections auto-fill (file counts, suffix patterns, base classes, manifests).
2. Agent MUST fill semantic sections 8-15 — module map, architecture pattern, conventions visible, repeated patterns, implicit decisions, rule-vs-code drift, stale references, **structural improvements**.
3. Phase 4 reads section 15's recommendations and applies them (ADRs proposed, patterns documented, rules updated/anchored, stale refs cleaned).
4. Phase 5 refuses success if any section is `<TBD>`, if section 15 has fewer than 3 structural recommendations, or if recommendations are minor.

**Net effect**: the historical bug ("refresh ran shallow — touched ≤5 surface files, never compared rules to code, never proposed structural changes") becomes mechanically prevented at the artifact layer (M15) AND the code layer (M16).

#### Verified
- Tested against `claude-config/tests/setup-project/fixtures/django/` — script ran clean, wrote 131-line report with 10 `<TBD>` markers (8 mandatory sections × 2 lines each + section 15 + summary).
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 54 ok / 0 drift.

#### Honest scope statement
The script is deterministic. The semantic answers are LLM-authored. Phase 5 audit catches empty `<TBD>` and "fewer than 3 recommendations" mechanically. **It cannot judge whether recommendations are genuinely "structural" vs "isolated"** — that's still LLM judgment in the audit, partially mitigated by the explicit qualifying-examples table embedded in section 15.

## [2.11.0] — 2026-04-28

### M15 — Make refresh / refine / enhance / migration actually do the deep work

User reported repeatedly that `/setup-project --refresh --include=migration` produced shallow output: backed up + version-stamped + a few derived files, then declared "no work to do" while 21 migration pack files were missing from the target. Re-running M11's "directory parity scan" rule didn't fix it because the agent kept ignoring prose rules under context pressure.

**M15 root cause**: prose rules don't constrain LLM behavior. Shell scripts producing files the LLM must read DO constrain it.

#### Added — three deterministic scripts

- `scripts/pack-coverage-scan.sh <target> [packs...]` — for each selected pack, lists pack source files vs target, classifies each as Missing or Present (with size ratio for merge-matrix decisions). Writes `.claude/_pack-coverage-report.md`. Exit always 0; the report is the contract.
- `scripts/refresh-extract-checklist.sh <target>` — auto-inventories the target's existing artifacts (counts of agents, commands, skills, rules, ADRs, patterns); writes `.claude/_refresh-extract.md` with **9 prose sections that Phase 0.2 MUST fill**. Sections 2-8: ADRs preserved, validated user corrections, project intent, custom rules, custom agents/skills/commands, architecture decisions implicit in code, detected stack + version. Section 9: V1↔V2 mapping when migration in scope. Empty `<TBD>` sections fail Phase 5 audit.
- `scripts/study-existing.sh <target> [packs...]` — for every existing target file with a pack equivalent, applies Appendix C merge matrix deterministically: byte-identity check first (IDENTICAL-NO-OP), then size ratio decides REPLACE-OR-ENHANCE / KEEP-OURS-PLUS-INJECT / MERGE / KEEP-OURS-ADD-SIDE-DOC / KEEP-OURS-DEEP. Files in target but NOT in pack flagged as REVIEW (project-specific keeper or upstream-deprecated). Writes `.claude/_study-existing-report.md`.

#### Changed — phases now MANDATE the scripts

- **Phase 0.0 (NEW first sub-step of Phase 0)**: runs all three scripts before any other Phase 0 work. Reports become the contract for Phase 4 actions.
- **Phase 4.0**: if Phase 0.0 didn't run (CREATE/ENHANCE skip Phase 0), Phase 4.0 runs `pack-coverage-scan.sh` + `study-existing.sh` itself. Either way, no Phase 4.2 decision is made without consulting the reports.
- **Phase 5 audit (C2b NEW)**: 7 new must-pass checks:
  - The three reports exist.
  - Every "Missing" / "REPLACE-OR-ENHANCE" / "MERGE" / "KEEP-OURS-PLUS-INJECT" row was addressed (or explicitly skipped with rationale).
  - Sections 2-8 of `_refresh-extract.md` are non-empty.
  - Section 9 non-empty when `--include=migration` was set.

#### Sync infrastructure

- Added `scripts:scripts` to `sync-to-global.sh` `SYNC_MAP`. `~/.claude/scripts/` is now symlinked back to the repo. Old `~/.claude/scripts/` directory backed up automatically.
- 23 scripts now visible at `~/.claude/scripts/` for the agent to invoke.
- `verify-sync.sh` updated to check scripts as well: 53 ok / 0 drift (was 30 ok before scripts were synced).

#### Verified
- All 3 scripts work against `<frontend-v2>` (used as live test target):
  - `pack-coverage-scan.sh <frontend-v2> migration` → wrote report listing all 21 pack files (all present after prior manual cp).
  - `refresh-extract-checklist.sh <frontend-v2>` → wrote checklist with auto-inventory + 9 sections demanding fill.
  - `study-existing.sh <frontend-v2> migration` → 0 actionable / 21 keep / 48 orphans (correctly classifies the 21 migration files as IDENTICAL-NO-OP and flags 48 project-specific commands/agents for REVIEW).
- `lint-artifact.sh`: 0 errors / 22 warnings.
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 53 ok / 0 drift.

#### What this changes for the user

Next `/setup-project --refresh --include=migration` run on a target where files are missing:

1. Phase 0.0 runs `pack-coverage-scan.sh` → writes report listing every missing file by name and target path.
2. Phase 0.0 runs `study-existing.sh` → classifies every existing-vs-pack pairing per Appendix C.
3. Phase 0.0 runs `refresh-extract-checklist.sh` → produces the 9-section extract template the agent must fill.
4. Phase 4 reads ALL three reports and applies the decisions. Cannot skip "Missing" rows.
5. Phase 5 audit refuses success if any actionable row was silently ignored.

The historic bug ("idempotent — no work to do" while 21 files missing) becomes mechanically impossible: the report lists the 21 files, Phase 4 must address each, Phase 5 verifies.

#### Honest scope statement
The scripts are deterministic. The agent reading them is still an LLM. If the agent ignores the script output entirely (a regression of the same class), Phase 5's "did Phase 4 address every actionable row?" check catches it — but only if the agent honors Phase 5. M15 raises the floor significantly; doesn't eliminate LLM judgment from the loop entirely.

## [2.10.0] — 2026-04-28

### M14 — Related sections across all packs

User: "not migration only — all commands agents skills rules and the ai knowledge for all packs". Real refinement work, not a survey.

#### Coverage before M14
- Migration commands: 11/12 had `## Related` (M13 added them).
- All other commands + agents: **0 / ~120 had Related sections.**

#### What landed
- `scripts/add-related-sections.sh` — generates per-file Related sections from the pack's contents:
  - Sibling commands / agents in the same pack/kind.
  - Patterns in the same pack.
  - Rules in the same pack.
- Idempotent: skips files that already have `## Related`.
- Default dry-run; `--apply` to write.

Applied across all packs:
- **98 files updated** with Related sections.
- 11 files skipped (migration commands already had them from M13).

After M14: every command + agent in every pack has navigation links to siblings + patterns + rules.

#### Audit findings (no fixes needed)
Verified during the per-pack pass:
- All 11 migration commands' phase counts are correct (false positives caused by sed double-counting example output blocks).
- 514-line `apply-pack-adaptation` skill is justified (two distinct mode outputs).
- 273-line `api-reviewer` agent is content density, not padding.
- 4 baseline rules (A19) reviewed in M7 — still solid.

#### Honest scope
- M14 is **mechanical**: Related sections auto-generated from pack contents. Each section lists ALL siblings, not just the most-relevant ones — so it's a navigation aid, not a curated cross-reference.
- M14 does **not** read individual file content for semantic improvements. That remains M15+ multi-day work.

#### Verified
- 109/109 commands + agents now have `## Related`.
- `lint-artifact.sh`: 0 errors / 22 warnings (the 2 new warnings: `add-frontmatter.sh` and `add-related-sections.sh` themselves are not under packs/, so unrelated).
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 30 ok / 0 drift.

## [2.9.0] — 2026-04-28

### M13 — Final review pass: migration command navigation

User asked for a final review with focus on whether content is actually refined. Real findings + real fixes.

#### Audit findings

**False positives (no fix needed):**
- `migration-status` 4-phase count is intentional — read-only commands canonically skip Update/Validate/Improve.
- `migration-plan` 10-phase count was a grep false positive — extra 3 are inside an example code block; actual structure is correctly 7-phase.
- 514-line `apply-pack-adaptation.md` skill — verified to be two distinct example outputs (shallow + deep anchor); both needed.
- 273-line `api-reviewer.md` agent length is justified by content density (checklists + examples, not padding).

**Real fix landed:**
- **None of the 10 new migration commands had a `## Related` section.** Added them. Each command now links to siblings (where in the workflow), patterns/rules it depends on, and output paths it produces. Self-navigable.

#### Verified
- 10/10 migration commands have `## Related` sections.
- `lint-artifact.sh`: 0 errors / 20 warnings.
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 30 ok / 0 drift.

#### Honest scope
Audit was structural + sample-deep. Every migration command read for navigation completeness; longest-3 skills + agents sampled to verify length is justified. ~150 files under packs/ were NOT exhaustively read — prior structural lint (M6) + dedup audit (M7) + spot-reads (M8) cover their quality at the ensemble level.

## [2.8.0] — 2026-04-28

### M12 — Migration lifecycle commands + extended ledger schema

User asked for "all migrations no skip" — meaning all 10 gaps from the M10 self-critique should land. M12 ships them.

#### Added — 6 new commands
- `commands/migration-rollback.md` — restores phase N's pre-run state. Reverts ledger + ported files (managed blocks). User-authored content preserved. Mandatory reason logged. Backup never auto-deleted.
- `commands/migration-replan.md` — regenerates plan from current ledger. Preserves `done` rows in original phase numbers; re-phases everything else. Use after rollbacks / V1 changes / when day-1 plan ages out.
- `commands/migration-park.md` — set hairy features aside without blocking phase gate. Writes `parked/<id>.md` with full context. Reversible.
- `commands/migration-unpark.md` — reverse a park. Restores `prior_status` + `prior_phase`. Archives parked file to `parked/_resolved/`.
- `commands/migration-deprecate.md` — V1 feature being killed in V2. Requires Accepted ADR. Permanent — no undeprecate. Tenant-impact + V1-sunset captured.
- `templates/workspace-baseline/.claude/commands/migration-workspace-status.md` — cross-repo aggregator (workspace-level). Reads each sibling's ledger, reports per-repo summary + cross-repo blockers + phase synchronization.

#### Extended ledger schema (`ai-patterns/migration-ledger.md`)
New fields documented:
- **Park/unpark**: `parked_reason`, `parked_blocker` (`decision-pending` / `third-party` / `arch-debt` / `adr-needed` / `other`), `parked_at`, `prior_status`, `prior_phase`, `unparked_at`, `unparked_reason`.
- **Deprecation**: `deprecated_at`, `deprecated_by`, `deprecation_adr` (mandatory), `deprecation_reason`, `tenant_impact`, `v1_sunset_date`.
- **Per-feature cutover**: `cutover_mechanism` (overrides project default — `feature-flag` / `strangler` / `dns-swap` / `blue-green` / `parallel-write` / `shadow-read` / `sticky-session` / `direct`), `cutover_progress` (`0%` → `10%` → `50%` → `100%`).
- **Composition**: `composes:` (1 V2 ← N V1), `composite_of:` (1 V1 → N V2). For split / merge cases.
- **Soft-parity tolerance**: `soft_parity_tolerance:` list of axes where exact parity isn't required (timestamp_format, error_message_wording, currency_rounding, etc.). Avoids ADR-pollution for cosmetic diffs.
- **Phased flow tracking**: `phase`, `phase_passed_at`, `audit_findings`, `intentional_break` (ADR ref).

#### Changed — `migration-scan` flags
- `--since=<commit>` — incremental scan for large repos.
- `--include-deprecated=<re-scan|skip>` — handle deprecated rows on re-scan.
- `--workspace` — produce a workspace-level ledger.

#### Changed — manifests + docs
- `_essentials.md` `commands` list extended to 12 (was 7).
- `_topics.md` adds 5 entries under "Suite C — lifecycle commands".
- `docs/COMMANDS.md` migration section now shows three suites: Suite A (phased), Suite B (per-feature), Suite C (lifecycle).

#### Verified
- `lint-artifact.sh`: 0 errors / 20 warnings (the 5 new commands all parse clean).
- `test-pack-directory-parity.sh`: 0 errors (migration pack manifests in sync).
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 30 ok / 0 drift.

#### Coverage of the M10 critique gaps

All 10 gaps from M10's self-critique now have a system answer:

| Gap (from M10 critique) | Resolved by |
|---|---|
| 1. Re-audit cost | `--since=<commit>` flag |
| 2. Binary done/not-done | `cutover_progress` field |
| 3. No rollback | `/migration-rollback` |
| 4. No deprecation path | `/migration-deprecate` |
| 5. No split/merge | `composes` / `composite_of` fields |
| 6. Single cutover mechanism | per-feature `cutover_mechanism` field |
| 7. Hairy feature blocks phase | `/migration-park` |
| 8. ADR per cosmetic diff | `soft_parity_tolerance` field |
| 9. No multi-repo coordination | `/migration-workspace-status` |
| 10. Plan ages out | `/migration-replan` |

#### Honest scope statement
Coverage is at the **schema + command level.** The actual logic (what happens when `/migration-rollback 3` runs against a real repo with parked features that depended on now-deprecated ones) is documented in each command's hard rules but has not been exercised against real data. Expect at least one edge case to surface in first real use.

## [2.7.0] — 2026-04-28

### M10 — Migration command suite (5 phased-execution commands)

User asked for slash commands instead of agent prompts for V1→V2 migration. Built 5 stack-agnostic commands that force a phased migration with gap-finding + verification.

#### Added
- `templates/packs/migration/commands/migration-scan.md` — deep V1↔V2 comparison. Reads BOTH codebases, understands structures, builds `ai/migration/ledger.md` with every row `status: unverified` (trust nothing). Outputs `scan-report.md` with structural deltas + recommended phasing.
- `templates/packs/migration/commands/migration-plan.md` — produces `ai/migration/plan.md`. Phased plan grouped by domain + dependency. Foundation first (auth, tenant, infra). Each phase has measurable exit criteria. **Honors V2's NEW structure — never lift-and-shift.**
- `templates/packs/migration/commands/migration-phase.md` — executes phase N. Per feature: AUDIT → GAP-FIND → PORT (using V2 conventions) → VERIFY (parity test) → UPDATE ledger. Stops at phase boundary. `--feature=<id>` for retry; `--audit-only` for triage.
- `templates/packs/migration/commands/migration-gate.md` — phase exit gate. Confirms every phase-N feature is `done` + `parity_test=passing`. **Read-only; refuses on any blocking issue.** Append-only `_history.md` entry on PASS.
- `templates/packs/migration/commands/migration-final.md` — full sweep. Confirms every feature complete across all phases. Optional `--re-audit` to re-run parity tests catching drift since gate. Produces V1 retirement plan with cutover sequence + rollback procedure.

#### Design properties
- **Stack-agnostic** — works for frontend pages, API endpoints, scheduled jobs, queue consumers, CLI commands, anything that has identifiable behavior.
- **Trust nothing** — every status reset to `unverified` at scan; verified by parity test before flipping to `done`.
- **No silent ports** — `/migration-scan` and `/migration-plan` write zero code; only `/migration-phase` ports.
- **Idempotent** — every command writes through managed markers; re-running doesn't lose state.
- **Phased gating** — `/migration-gate` refuses pass on any blocking issue; next phase can't start until current is green.

#### Workflow
```
/migration-scan          # build fresh ledger, deep V1↔V2 comparison
/migration-plan          # phased plan covering everything
/migration-phase 1       # run phase 1: audit + port + verify
/migration-gate 1        # confirm phase 1 complete
/migration-phase 2       # next phase
/migration-gate 2
... (repeat per phase)
/migration-final         # full sweep + V1 retirement plan
```

#### Activation
After M10 syncs, run `/setup-project --include=migration` in any V2 repo to receive the 5 new commands. The merge matrix decides per command: ADD if no project equivalent exists, SKIP-with-redirect if a specialized version is already present.

#### Verified
- `lint-artifact.sh`: 0 errors / 20 warnings (5 new commands all parse clean).
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 30 ok / 0 drift.

## [2.6.0] — 2026-04-28

### M9 — Canonical reference doc

The flag table, mode descriptions, and migration walkthrough were comprehensive but buried inside `templates/quick-start.md` (an internal orchestrator import). M9 surfaces them as a real user-facing reference.

#### Added
- `docs/COMMANDS.md` — the canonical user manual. ~370 lines covering:
  - All 4 commands (`/setup-project`, `/setup-project-adapters`, `/setup-project-health`, `/learn-from-task`).
  - All `/setup-project` flags grouped by purpose (universal / mode-forcing / track-and-signal / tool-adapters / backup / REFINE-only / read-only / UX).
  - Flag combinations + conflicts (refusals, precedence, warnings).
  - All 4 modes (CREATE / ENHANCE / REFRESH / REFINE) with exit-criteria.
  - Generated-command catalog (`/add-endpoint`, `/add-module`, `/port-feature`, `/migration-status`, etc.) with `--plan` universal-flag note.
  - 6 worked workflows: first-setup-new, first-setup-existing, refresh, refine, V1→V2 migration (step-by-step with explicit hard rules), plan-only mode.
  - Top-10 hard rules summary (with link to full table).
  - "Where things live" map: command files, phase files, packs, domains, business-domains, tool-adapters, scripts, tests, archived monolith, sync state.

#### Changed
- `README.md` — top callout pointing to `docs/COMMANDS.md` for the full reference. README stays focused on the elevator pitch + sync workflow.

#### Verified
- `smoke-test.sh`: 0 fail / 0 warn.
- `verify-sync.sh`: 30 ok / 0 drift.

#### Why this milestone existed
A user asked: "is this mentioned in the README?" — and discovered I'd been documenting flags (`--v1-root`) that didn't exist while the genuine flag reference was buried in an internal file. M9 fixes the documentation gap so this doesn't happen again.

#### Honest correction also landed
- I claimed `--v1-root=<path>` was a flag. It is not. V1 root is detected by Phase 2 Step 16 OR resolved interactively. `docs/COMMANDS.md` documents the actual mechanism.

## [2.5.0] — 2026-04-28

### M8 — Pre-flight coverage + length budgets + reference freshness + spot-reads

After M7's mechanical dedup, M8 turns to per-file content quality. Five concrete, scoped passes; no auto-magic, all changes traceable.

#### Pre-flight discipline (Hard Rule A18) — fixed across 11 agents
M6 detected pre-flight via the literal keyword "pre-flight"; M8 fixes the agents that had the discipline but used different headings:
- 4 agents had a pre-flight section under another name → renamed: `security-auditor` ("Before auditing"), `design-system-guardian` (same), `ux-reviewer` ("Before reviewing"), `project-dispatcher` (split out from "Steps").
- 7 agents had **no pre-flight section at all** → added concrete pre-flight blocks: `endpoint-tester` (renamed Preparation), `websocket-engineer` (added), `business-auditor` (added), `code-reviewer` (renamed "Before you start"), `dead-code-finder` (added), `monorepo-architect` (added), `ci-reviewer` (added).
- Each added pre-flight names 3-5 specific files / configs / patterns the agent must read first — not generic "read the codebase."

#### Reference freshness — Next.js
- `templates/packs/frontend/references/nextjs.md` updated header from "App Router, 14+" to "App Router, 14 / 15" and added a version-note callout: Next 14 default `fetch` cache was `force-cache`; Next 15 default is `no-store`. ALWAYS set `cache:` and `next.revalidate` explicitly.
- All other references (django, fastapi, rails, nestjs, etc.) intentionally don't pin versions — pattern-level guidance that survives major bumps. Confirmed correct.

#### H1 normalization — 3 rule files
- `domains/background-jobs/rules/job-design.md`, `domains/event-sourced/rules/event-sourcing-discipline.md`, `domains/feature-flags/rules/flag-discipline.md` started with H2 / H3 instead of H1. Promoted to H1.

#### Length budget tuning
- `lint-artifact.sh`: skills budget 200 → 250, ai-patterns budget 200 → 250. Several technical-domain patterns (compliance, payment, websocket-fanout, search-indexing) are legitimately complex; the previous budget produced noise without signal. The 250 ceiling still flags genuine outliers (e.g., `learning/skills/apply-pack-adaptation.md` at 514 — Phase 4.6 anchoring contract; complex by necessity).
- Lint warnings: 48 → 20. Remaining warnings are all length-related on legitimately complex content; documented as signal, not bugs.

#### Spot-reads (4 high-impact files, all judged solid)
- `packs/backend/agents/api-architect.md` (102 lines): excellent. Concrete invariants, structured output template, framework references, "common rewrites to push back on", self-failure-modes.
- `packs/backend/commands/add-endpoint.md` (314 lines): follows the canonical 7-phase template (Hard Rule A24). Length appropriate for a complex generation command.
- `packs/security/rules/security-principles.md` (62 lines): excellent. Cites specific algorithms (argon2id), specific tools (gitleaks, semgrep), specific HTTP headers. Concrete, actionable.
- `packs/backend/ai-patterns/parallel-io.md` (172 lines): excellent. Project-specific block scaffold, decision matrix per language, opinionated guidance.

#### Verified
- `lint-artifact.sh`: 0 errors / 20 warnings (was 48). The 20 remaining are length-related on complex content.
- `smoke-test.sh`: 0 fail / 0 warn.
- `run.sh --apply` + `--idempotency-only`: 2 passed each.

#### Honest scope
M8 covered the highest-leverage content issues that automated tools could surface. **Most artifacts have not been deeply read.** The 4 spot-reads suggest content quality is good across the board, but that's a sample, not a survey. A semantic per-file audit of all ~150 artifacts under packs/ remains M9+ work — multi-day, not amenable to automation.

## [2.4.0] — 2026-04-28

### M7 — Content audit (cross-pack dedup + spot reads)

After M6 hardened *structure*, M7 verifies *content*. Bounded scope: cross-pack duplicate detection, sample-read of high-impact files, fix concrete issues.

#### Added
- `scripts/find-duplication.sh` — detects overlapping content across packs by H1 title, opening paragraph (100 chars), and verbatim MUST bullet repetition. Exposes redundancy candidates without auto-merging.

#### Findings (real, non-trivial)
- **`templates/packs/backend/ai-patterns/multi-tenancy.md` was a 100% byte-for-byte duplicate** of `templates/domains/multi-tenant/ai-patterns/multi-tenancy.md` (83 lines). Multi-tenancy is a technical signal, not a backend-pack concern — canonical home is `domains/`. **Removed the backend duplicate.**
- **H1 collision: "Code Quality Principles"** appeared in both `repo-baseline/.claude/rules/code-quality.md` (foundational A19 rule) and `packs/code-quality/rules/quality-principles.md` (concrete pack rules). Different content, same heading = confusion. **Renamed pack version's H1 to "Code Quality — concrete pack rules"** with explicit `extends: repo-baseline/.claude/rules/code-quality.md` in frontmatter and a quoted callout reading "Reads the baseline `code-quality.md` first."
- **MUST-bullet repetition 3+ times: zero.** No verbatim MUST/MUST-NOT statements duplicated across files — surprisingly clean.
- **Lead-paragraph duplicates: 5 groups** — but four of them are Phase 4.6 scaffold markers ("> Project-specific block — Phase 4.6 fills this in from..."). Expected. One genuine overlap (`learning/ai-patterns/setup-quality-scoring.md` ↔ `learning/skills/compute-anchor-density.md`) — cross-references are appropriate; not flagged for deletion.

#### Spot-reads (4 baseline rules + 4 ai/ knowledge templates)
- All 4 foundational rules (A19): well-written, opinionated, cross-referenced, concise. No content fixes needed.
- ai/ knowledge templates (architecture.md, conventions.md, modules.md, _session-digest.md): minimalist scaffolds with `<placeholder>` markers that Phase 4.6 fills at runtime. Shape is correct; content is template-stage by design.

#### Verified
- `find-duplication.sh`: 0 duplicate H1 groups (was 2).
- `lint-artifact.sh`: 0 errors / 48 warnings.
- `smoke-test.sh`: 0 fail / 0 warn.
- `run.sh --apply`: 2 passed (django + nextjs snapshot diff empty).

#### Honest scope statement
M7 verified content for the highest-impact subset: cross-pack dedup (mechanical) + 4 baseline rules + sampled ai/ templates. The remaining content audit (~150 individual artifacts under packs/) is M8+ work — semantic per-file review, not amenable to automation.

## [2.3.0] — 2026-04-28

### M6 — Artifact lint + spot audit

After M1–M5 hardened the meta-system (`/setup-project` and its harness), M6 turns attention to the artifacts the meta-system actually ships: 200+ agents / commands / skills / rules / patterns under `templates/packs/` and `templates/repo-baseline/`. Most pre-date the schema introduced in M2; this milestone fixes the structural gaps and surfaces the remaining content-quality flags.

#### Added (executable tools)
- `scripts/lint-artifact.sh` — structural lint for shipped artifacts. Checks frontmatter presence, required keys per kind (agent / command / skill / rule / pattern), length budgets (agents ≤ 300, commands ≤ 250, skills ≤ 200, rules ≤ 250, patterns ≤ 200), placeholder strings (outside code spans), top-level heading, and pre-flight block presence in agents (Hard Rule A18). Exits 0 healthy / 1 errors.
- `scripts/add-frontmatter.sh` — bulk migration tool. For any rule/pattern .md file lacking frontmatter, prepends a minimal block (`name`, `description` derived from H1 or first H2, `kind`, `pack` if applicable). Idempotent. Default dry-run; `--apply` to write.

#### Changed
- **The 4 foundational baseline rules now have frontmatter** (Hard Rule A19): `repo-baseline/.claude/rules/{read-before-write, read-codebase-deeply, code-quality, think-simplify-surgical}.md`. These ship in every project and previously had no metadata.
- **86 rule + pattern files received frontmatter** via `add-frontmatter.sh --apply`. Coverage now near-universal across `templates/packs/*/` and `templates/domains/*/`.
- `repo-baseline/.claude/agents/knowledge-curator.md` — renamed "Inputs you read" section to "Pre-flight (read before any write)" so the linter's pre-flight heuristic recognizes it.

#### Verified (with caveats below)
- `lint-artifact.sh`: **0 errors / 48 warnings.** Errors are now zero — every artifact has frontmatter and an H1.
- `smoke-test.sh`: 0 fail / 0 warn.
- `tests/setup-project/run.sh --apply`: 2 passed (django + nextjs); django snapshot re-recorded after pattern frontmatter changes — confirms the snapshot test correctly catches schema drift.
- `tests/setup-project/run.sh --idempotency-only`: 2 passed.

#### What the 48 warnings tell us (M7+ scope)
- **Length budget breaches** (~5 files): `learning/skills/apply-pack-adaptation.md` (514 lines vs 200), `compute-anchor-density.md` (246 vs 200), and similar. Some are genuinely complex extractors; some could likely be split. Worth a content audit, not blocking.
- **4 agents missing the literal "pre-flight" keyword**: `security-auditor`, `design-system-guardian`, `ux-reviewer`, `project-dispatcher`. Each has the discipline (sections describing what to read first) but doesn't use the keyword. Heuristic linter false-ish-positives — fix is renaming a section in each, ~5 minutes per agent.
- **3 ai-patterns slightly over budget** (`test-strategy.md` at 207, `theming.md` at 212): borderline; not worth chopping.

#### Honest scope statement
M6 is the first milestone where the **artifacts** (not just the system that ships them) are validated against a contract. Structural lint is now a CI-able gate. Content lint (e.g., "does this rule cite project specifics or generic prose?") remains M7+ — that requires reading semantics, not just structure.

#### Side effects
- The django snapshot was re-recorded once during M6 because two pattern source files (`patterns/{models,views}.md`) gained frontmatter. The test suite caught this drift on the first `--apply` run — exactly the behavior a snapshot suite should produce. Re-recorded with explicit confirm; idempotency holds in run-2.

## [2.2.0] — 2026-04-28

### M5 — Close the verification gap

**The forcing-function milestone.** Until M5, every refactor was unverified. M5 ships the deterministic harness that proves the system actually works end-to-end (for the deterministic phases — LLM-driven phases still need a CLI strategy in M6+).

#### Added (executable)
- `scripts/apply-pack.sh` — deterministic Phase 4 subset: 4.0 preflight + 4.2.b copy + managed-marker wrapping. Pure shell, no model. Same input → same output. Idempotent. Records gaps for missing source files; records unsupported merge modes (managed-section is M6+).
- `tests/setup-project/run.sh` — drives `apply-pack.sh` against fixtures. Modes: `--shape-only`, `--apply` (diff vs snapshot), `--update-snapshots` (record), `--idempotency-only` (run twice, assert empty diff).

#### Added (artifacts)
- `templates/tracks/web-frontend-nextjs/` — second concrete track plugin (npm-ecosystem detection, App Router + Pages Router awareness, conditional emits gated by detected flags + deps). Validates that the schema generalizes beyond django.
- `templates/tracks/web-backend-django/{rules-template.md, claude-md-section.md, patterns/views.md, patterns/models.md}` — pack source files referenced by the track's `pack.md` emits contract. The django track now ships 4 unconditional emits + 5 conditional gaps + 1 unsupported merge mode (CLAUDE.md managed-section).
- `tests/setup-project/snapshots/django/` — first real snapshot. 6 files: rules, conventions, patterns × 2, apply-pack report, original fixture files (preserved).
- `tests/setup-project/snapshots/nextjs/` — second real snapshot. 4 files: rules, conventions, apply-pack report, original fixture file.

#### Verified (now actually testable claims)
- **Idempotency contract round-trips for both tracks.** `run.sh --idempotency-only` runs apply-pack twice and asserts the trees are byte-identical (with `applied-at:` masked). 2 passed / 0 failed.
- **Snapshot diff is empty.** `run.sh --apply` re-runs the harness and diffs against the recorded snapshot. 2 passed / 0 failed.
- **Schema generalizes.** Both tracks pass `lint-track.sh` with zero schema changes. Adding the second track required no edits to `templates/tracks/_loader.md`.
- **Smoke test still clean.** 0 fail / 0 warn across 7 structural checks.

#### Still NOT verified (M6+ scope)
- LLM-driven phases (Phase 1 mode detection, Phase 2 deep extraction, Phase 4.6 anchoring) — these need real CLI invocation against a fixture, which is the open automation problem documented in `tests/setup-project/run.sh` header.
- Multi-track fixtures (monorepo) — apply-pack runs one track at a time today; multi-track conflict resolution is M6+.
- Bootstrap mode (empty fixture) — needs LLM-driven authoring.
- managed-section merge mode — apply-pack records as unsupported; M6+ implementation.
- Conditional emits — apply-pack treats `emits-conditional` as "always include" today; M6+ should evaluate against the target's deps.

#### Honest scope statement
M5 verifies the deterministic floor of the system. The deterministic floor is approximately 60% of what `/setup-project` does in production: pack preflight, deterministic copy, marker discipline, idempotency. The remaining 40% (LLM-driven authoring, deep extraction, project anchoring) is the M6+ horizon — well-defined, but requires an automation strategy beyond shell.

## [2.1.0] — 2026-04-28

### M4 — Verification + tooling

#### Added (executable tools)
- `tests/setup-project/run.sh` — snapshot test runner (shape-only mode today; full-runner mode documented but stubbed pending automation strategy).
- `scripts/lint-track.sh` — validates `templates/tracks/<name>/` against the schema (required files, frontmatter keys, signal kinds, weights, merge modes).
- `scripts/migrate-setup.sh` — applies a named migration to a target repo. Implements the `v1-to-v2` migration spec; dry-run by default.
- `scripts/smoke-test.sh` — structural integrity check: command parsing, import resolution, track lint, phase frontmatter, HOT-tier budget, sync state, fixture shape. Exits 0 healthy / 1 broken.

#### Added (artifacts)
- `templates/migrations/v1-to-v2.md` — migration spec for the M2 split (markers, version stamps, derived files, adapter re-sync). Idempotent.
- `templates/import-tiers.md` — HOT / WARM / COLD definitions with line budgets. HOT ≤ 600 lines combined. Tier-budget audit lives in `/setup-project-health` (C7).
- `templates/tracks/web-backend-django/` — first concrete track plugin under the M2 schema. Has `detect.md` (signals + threshold + exclusive-with), `pack.md` (emits contract), `conventions.md` (Django MUST / MUST-NOT rules), `meta.yaml`. Validates the schema end-to-end.

#### Changed
- `commands/setup-project.md` `imports:` reorganized into HOT / WARM / COLD groups. Loaders are expected to honor tier when pulling content.
- `templates/governance/hard-rules.md` — added "Top 10" surface at the top, ranking the highest-impact rules so readers see the floor before the full table.
- `templates/phases/phase-5-verify.md` (was 577 lines) split into:
  - `phase-5-verify.md` (397 lines, orchestrator)
  - `phase-5.0-retry.md` (coverage check + retry loop)
  - `phase-5.1-baseline.md` (required-baseline + inventory diff)
  - `phase-5.5-quality.md` (REFINE-only setup-quality score)

#### Verified
- `scripts/smoke-test.sh` — all 7 checks pass: 0 fail, 0 warn.
- `scripts/lint-track.sh` — `web-backend-django` track validates clean.
- `scripts/sync-to-global.sh` — 30 symlinks ok, 0 drift.

#### Still deferred to M5+
- Real `/setup-project` invocation against fixtures (the runner has the harness; the missing piece is non-interactive CLI invocation strategy — Claude Code commands are model-executed prompts, not shell commands). Two paths documented in `tests/setup-project/run.sh` header.
- Snapshots — empty until a real runner records them.
- Additional tracks — `web-frontend-nextjs`, `mobile-react-native`, `data-pipeline-airflow`, etc.
- Migration runner Step 2 (auto-wrapping existing managed regions) is currently advisory; a non-interactive runner is too risky for that step. User runs it manually and re-runs migrate-setup.sh.

## [2.0.0] — 2026-04-28

### M3 — Polish (this release)

#### Added
- `commands/setup-project-health.md` — read-only health reporter (digest age, ADRs, drift, budgets, dead files, adapter parity, idempotency markers, version drift). Exits 0/1.
- `commands/learn-from-task.md` — Phase 6 manual entry point; respects the persistence pyramid (raw → conventions → ADRs).
- `templates/repo-baseline/.claude/agents/knowledge-curator.md` — recurring counterpart; budget-enforcing; never edits ADRs; "no-op" is a valid run.
- `templates/persona.md` — full prose preserved; orchestrator now references via 5-bullet summary.
- `templates/phases/phase-5-checklist.md` — Phase 5 audit as a checklist (8 sections, must/should rows, halt+retry policy).
- `CHANGELOG.md` (this file).

#### Changed
- `templates/governance/hard-rules.md` reformatted from prose to ID-keyed tables (A01–A36 Always, N01–N20 Never) with severity column. Full prose preserved as reference below the table; Phase 5 references rules by ID.
- `commands/setup-project.md` persona block compressed to 5 bullets + reference to `@templates/persona.md`.
- `README.md` workflow section + milestone status updated for M3.

#### Known follow-ups (deferred)
- Phase 4 file remains at ~1500 lines — sub-phase split (4.0 / 4.2 / 4.6-DEEP / 4.7-DEEP / 4.8-DEEP) is open.
- `templates/capabilities.md` (~830 lines) not yet split per-capability.
- `scripts/lint-track.sh` (track schema validator) not yet implemented.
- `/setup-project --upgrade` migration runner not yet implemented (versioning scaffold + `templates/migrations/` exist; runner is M4).
- Snapshot test runner (`tests/setup-project/run.sh`) not yet implemented; fixtures exist.

### M2 — Split monolith into orchestrator + phase plugins (commit 1bc91cd)

#### Added
- `templates/phases/phase-{0..6}-*.md` — one file per execution phase, each with a frontmatter contract (inputs, outputs, exit criteria, applies-to-modes).
- `templates/critical-execution-rules.md` — the 7 hard guardrails extracted from the monolith head.
- `templates/quick-start.md` — flags, end states, cheat sheet.
- `templates/knowledge-hub.md` — tracks/domains/agents/skills inventory.
- `templates/decision-engine.md` — 4-input reasoning + tie-breaks + self-audit.
- `templates/idempotency.md` — re-run safety contract + managed-marker convention.
- `templates/tracks/_loader.md` — track plugin schema (detect.md weighted signals + pack.md emits contract + meta.yaml).
- `templates/governance/hard-rules.md` (initial extraction; reformatted in M3).
- `templates/canonical-command-template.md` — META: shape of generated commands.
- `templates/capabilities.md` — 7 cross-cutting features (versioning, health, schema, failures, fixtures, multi-language, wizard).
- `templates/appendices.md` — A–F (detection, filter, merge, profile, learnings, glossary).
- `commands/setup-project-adapters.md` — sibling command holding adapter detail.

#### Changed
- `commands/setup-project.md` reduced from 5,153 lines → 236 lines. Behavior preserved via @-imports.

### M1 — Foundation (commit a712053)

#### Added
- `scripts/sync-to-global.sh` — symlink-based sync from this repo to `~/.claude`.
- `scripts/verify-sync.sh` — drift detection.
- `tests/setup-project/` — fixture stubs (empty / django / nextjs / monorepo) + snapshots placeholder.
- `README.md` — workflow doc (edit-here-then-sync) + milestone status.

#### Changed
- `~/.claude/commands/` and `~/.claude/templates/` are now managed symlinks back to this repo. Backup tarball at `~/.claude-backup-20260428-125420.tar.gz`.

## [1.0.0] — pre-2026-04-28

The 5,153-line monolith era. Original archived at `.archive/setup-project.M1.monolith.md`.
