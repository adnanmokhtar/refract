---
artifact: canonical-command-template
purpose: The shape of a command that Phase 4 writes INTO a target repo. Not the shape of /setup-project itself.
imported-by: Phase 4 when generating commands into a target repo's .claude/commands/.
---

# The shape of a generated command

Write one only when no pack command fits (`phase-4-templates.md`). A pack command is installed as it is.

Seven phases exist. A command uses the ones its job needs and says which on top.

```
Understand → Organize → Retrieve → Generate → Update → Validate → Improve
```

## Phase selection

| Kind of command | Phases |
|---|---|
| Build or add | All 7 |
| Fix | All 7. Phase 4 starts with a failing test |
| Audit or review | 1, 2, 3, 6. It ends in findings and changes nothing |
| Upkeep of `ai/` | 1, 3, 5, 6 |
| Look something up | 1, 3 |

A phase that does not apply gets one line, so that nobody takes it for forgotten: `## Phase 4 to 7: not used. This command only reads.`

## The file

````markdown
---
description: <when to use it, the words a person would type first, then what it is not for>
---

# /<name> [<args>]

<what it does, in two lines>

**Phases**: <numbers>

## Use it for / not for
- For: <2 to 4 cases>
- Not for: <case: the command that is>

## Phase 1: Understand
- Say what done looks like and what is out of scope.
- To ask or stop goes through the project's `askPolicy` (`.claude/templates/snippets/ask-policy.md`). Never write "ask the user" into the command itself.

## Phase 2: Organize
- <the steps, and which agent or skill does each>

## Phase 3: Retrieve
- The list in `.claude/templates/snippets/phase-3-always-reads.md`. Link to it, never paste it.
- <the patterns and rules of the signals this repo has: tenancy, payment, webhook, AI>
- The file to change, and one or two siblings. Mirror them.

## Phase 4: Generate
- <real steps, real commands, this repo's names>
- Independent parts go to agents side by side. One writer per file.

## Phase 5: Update
- <only what the work changed: ai/status.md, ai/modules.md, a decision, a pattern>

## Phase 6: Validate
- <this repo's lint> · <typecheck> · <tests of what was touched>
- A screen: look at it. An endpoint: call it. A query: read its plan.
- A check fails: stop and report it. Never hide it.

## Phase 7: Improve
- `/learn-from-task`

## Output
<result in one line, files changed, checks run with their results, what is left>
Status: COMPLETE | BLOCKED on <what> | NEEDS REVIEW

## When it goes wrong
- <what fails: what to do>
````

A command that gates on a search, routes by intent, or checks logging parity links to the page for it in `templates/snippets/`. It does not write its own.

## Phase 3.5 — Handoff

Only with `--plan`. A command that says it takes `--plan` **has this section**. A flag in the text with no section behind it is read, ignored, and the work gets built.

1. Do phases 1 to 3. Change nothing.
2. Write `.claude/plans/<command>-<slug>-<YYYYMMDD-HHmm>.md`. Slug: from the first argument, 30 characters or fewer.
3. Its sections and their order are in `.claude/plans/README.md`. The Plan ID is `<project>-<4 characters>`.
4. Print the path, the Plan ID and the next step: `/execute-plan <file>` to build it, `/verify-plan <file>` to check it after.
5. Stop. No Phase 4, no line in `ai/status.md` or the changelog: nothing was built.

A plan is good when:

- a person or a tool can build from it and its `Inputs` alone;
- every path and name in it exists today;
- each constraint can be checked: "adds no dependency", not "keeps the code clean";
- no placeholder is left.

The full rules of the flag: `templates/snippets/plan-flag.md`. How each other tool gets it: that tool's adapter page.

A project's older commands may lack this section. `/setup-project --refresh` brings it.
