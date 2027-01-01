---
purpose: Who looks at a change, picked by what it touches; what each one is sent, when, and what they cost. Read by every command that builds or fixes.
---

# The team of a change

Never pick the readers from memory. The script reads the branch's files and names them:

```
python3 .claude/scripts/card-file.py team <file> --base=<base>                        # a change with a card's file
python3 .claude/scripts/card-file.py team --base=<base>                               # one without: work asked for in plain words
```

Without a card it reads the size and the kind from the branch's files; `--size` and `--sensitive` say it better when you know.

| It touches | Beside `plan-critic`, before the code | Once the code is committed |
|---|---|---|
| medium and large | | `code-reviewer` |
| anything above `line` | | `app-tester` where there is an app to open |
| a screen | a new page or flow: `ux-designer` | `ux-reviewer`; large, `ui-reviewer` too: below it `code-reviewer` reads the same files for the same faults |
| a figure of money | | `domain-model-auditor` |
| the database's shape | a new table: `schema-architect` | `schema-reviewer` |
| who may do what; medium and large, a route or a guard | | `security-auditor` |
| medium and large, a query, a report, an export, a job, a cache | | `performance-reviewer` |
| medium and large, a call to an outside service, a webhook, a queue, a consumer | | `resilience-reviewer` |
| large, its tests | | `test-reviewer` |

**The kind is known in the plan, not after the code.** `card-file.py ready` reads it from the files the card names and prints what that
reader will ask, so that the plan answers it: which index, how many rows for the rows shown, what makes them more, who may, what
another tenant gets. A small card with a read answers `Cost:`, one with a door `Access:`. Where the project has a `measure` command, a
changed read carries its line in `## Review`, whatever the size: `- measured: <read>: <n> → <n>`, or `not needed: <why>`.

A project says in `.claude/testing.json` where its own files live, `"team": {"performance-reviewer": "\\.queries\\.ts$"}`, how its app
starts, `"app": "<command>"`, and which module a tester's script starts from, `"walk": "<path>"`. A door the product answers at
differently, such as a customer's own domain or an installed app, is named in `"alsoWalk"`: a change that can break there is walked
there too, and the card says so (the script's header has the shape).

What a person once asked to be minded is in `.claude/remember.json` (`remember.py --help`): `card-file.py ready` and `team` say each entry
the work touches, and "## Review" answers it: `- <short name>: <what was done, or why it does not apply>`.

**The rule, its file and its test move together.** A rule of the business names the file that decides it and the test that holds it, so
`ready` lists the rules on the files a plan names, before any code, and `team` those that name a changed file and were left as they
were. Whoever reads the code says of each: still true, or not; an untrue one is mended in this change with its test. "Rules:" on the
card ends with how many were read, "3 still true", and `check` counts them.

**A small change has one reader of its code, or none.** Money, access or the schema: its specialist alone, with the whole change, who
also asks what `code-reviewer` asks. Nothing sensitive: you read your own diff again as the script prints, and its checks run. On eleven
small changes a general reader took 40% of the time and found one fault the checks would not, a figure of money.
In Claude Code the stop hook `readers-gate` asks for a specialist nobody sent, and for `app-tester` on any change above a line; in another tool, run the script before you report.

## Sending them

- **All in one message, once, beside the checks.** None waits for another.
- **Each gets only its own:** the ask, the card's file, the files the script printed for it with the file that holds their change
  (`.claude/evidence/diffs/<agent>.diff`, whole functions round each edit), and who holds the rest. It reads that first and gathers
  nothing again. Never the builder's story. They run no suite.
- **On a large change every file has one reader for its logic,** its specialist, who also asks what `code-reviewer` asks of every
  file (a wrong result, a lost or doubled write, an outside value trusted). `code-reviewer` keeps the files nobody holds, the ask line by
  line, and the places the change should have reached. A list over 100 files is cut in two, by area, for two of the same reader.
- **Ten minutes.** A reader hands in what it has and names what it did not read; the hook `agent-clock` tells it when.
- **`app-tester` closes the change,** whatever command built it: a walk of the ask, then free play, while the others read the code. The clock
  stops it at ten minutes. Start the app when you commit, before you send anybody: its build is not the tester's time.
- Experts who hunt with no script, over several finished cards or an area: `/tester`. Never a step of one card.

## After

**Nobody stands waiting.** The readers hand in minutes before the tester. Break or keep each finding, and once the checks are in fix
theirs while the tester still walks: a built app keeps serving the commit it started from. Do not start it again, nor build in its
folder, before the tester is done; where `app` is a server that reloads on an edit, start it from a second worktree at that commit.
The tester's findings join the same **one** round. Then, side by side: the checks again, on a medium or large change
`code-reviewer` on the fixes alone, and the tester's same script again, which you run yourself on the app built from the fixed commit. No second round unless one of these is red.

One line each in `## Review`: `- <agent>: <n> found, <n> fixed`. A line whose files hold nothing of its kind:
`- <agent>: not needed: <why>`. The tester's says how far it got, `- app-tester: <n> found, <n> fixed, walked <n> of <n>, played <n>`, and on
a changed screen it is never "not needed". Not installed: `UNREVIEWED(<agent>)`, naming `/setup-project --include=<pack>`. `card-file.py check`
refuses a card with a reader of the code missing; who read the plan is said in the card's plan.
