---
description: Turn a rough idea, one-liner or ticket into a prompt file that is ready to run, and name the command to run it with. Use for 'refine this prompt', 'turn this one-liner into a proper brief before I run it', 'write me a good prompt for X', or a richer input ahead of /scaffold-project or /audit. It writes the prompt and never runs it. Not because a request is vague (/do), not when a spec already exists, not for a tracker ref (/task).
compatibility: Writes one file under ai/, so an idea that must stay off disk is refined in the chat instead. Works in any repo, an empty one included. One stop for the person at the end; `--interview` adds question rounds before the draft.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /refine-prompt "<rough idea>" [--interview] [--no-prompt]

Write the prompt a specialist would want to be handed. **Output only:** save it, print its `Run:` line, stop. Never run it.
`-` reads the idea from stdin. A spec, a refined prompt or a ticket already covers it: point at that instead of writing a second one.

## 1. Understand and classify

Read the meaning, not keywords: the action, the target, the stack, how much of the project it reaches. Say one line and go on, with no stop:

> *You want to `<action>` `<target>` (`<class>`, runs with `/<cmd>`).*

Pick **one** class. Two fit: take the narrower and say so at the end. None fits: `generic`. Never force one.

| Class | The ask | Run with | The prompt also carries |
|---|---|---|---|
| `new-project` | an app from nothing | `/scaffold-project` | the domain spec: [`refine-prompt-full.md`](../templates/snippets/refine-prompt-full.md) (`.claude/templates/snippets/`, else `~/.claude/templates/snippets/`) |
| `frontend-feature` | a page, form, table, modal | `/add-feature` | route and surface · components · loading, empty, error, success · data read and written, and from where · keyboard, focus, ARIA · small screens · tokens to use |
| `backend-endpoint` | an endpoint or API | `/add-endpoint` | verb and path · request fields with validation · response and status · each error: code, when, message · who may call, tenant scope · idempotency and side effects · tables touched |
| `module` | a module or service | `/add-module` | its boundary · public interface · dependencies · which data it owns |
| `bugfix` | broken, wrong, crashes | `/fix-bug` | steps to repeat · expected and actual · suspected `file:line` · what else uses this path · the assertion that fails today |
| `audit-multi` | review several axes, readiness | `/audit [--target-rps=N]` | axes · scope · the number that means "ready", or "no number: qualitative" · the worry behind it |
| `audit-focused` | one axis | `/security-audit`, `/perf-audit`, `/i18n-audit`, `/design-review` | the same, for that axis |
| `optimize` | clean up, faster, several areas | `/optimize [<scope>]` | scope · suspected hot spots · budget |
| `refactor` | move, extract, rename one thing | `/refactor <target>` | exact target · which move · what must not change |
| `align` | drift from a convention | `/align [<scope>]` | the drift · the shape to converge on |
| `unify-surfaces` | every table, form, header behind one | `/unify-surfaces` | the surface · the shared component · its consumers |
| `polish` | finish a page, module, API | `/polish [<scope>]` | scope · which finish matters most |
| `migrate` | port V1 | `/migrate [<scope>]` | V1 source · V2 target · what must match |
| `migrate-spot` | port one V1 feature | `/migration-recheck` | the feature · V1 reference · what differs |
| `spec` | what should we build | `/analyze-task` | the feature · the unknowns · who decides |
| `generic` | none of these | `/do` | nothing more |

A command not installed here (`.claude/commands/`, `~/.claude/commands/`) falls back to `/do`; say so.

**Weight:** `light` is one surface or one file: the core and only the class rows that matter. `medium` is one feature in several places.
`heavy` is a whole project, several axes, or a contract others depend on.

## 2. Read before you write

What the project already answers is neither a question nor a guess: `.claude/_extracted-codebase.md` and `_extracted-idioms.md` (real
wrappers, names, error shape), `CLAUDE.md`, the files the idea touches and one sibling, `ai/decisions/`, earlier
`ai/prompts/` and `ai/ideas/`. Skip what is absent. Search for every place the thing appears: a filter, a print, an export, a second portal.
The place nobody named is what the next run misses.

**`--interview`, before the draft:** run [`interview-loop.md`](../templates/snippets/interview-loop.md). Ask only what a section of this prompt needs
and no file answers; each question names the section its answer changes. Rounds of up to 4, until nothing is `OPEN`. A question
the person did not close is `DEFERRED` with its owner, never answered for them. `--no-prompt` turns it off.

## 3. Draft

```markdown
# Execution-ready prompt — <slug>

> **Task class:** <class>   **Run with:** `/<command>`   **Weight:** <light|medium|heavy>

## Objective
<one sentence someone can observe to be true>

## Context
<where it lives, what exists today, why now; real files and names>

## Scope — IN
- <item, with every place it appears>

## Scope — OUT (non-negotiable anti-goals)
- <what this does not do>

## Constraints
- <reuse X, follow Y, budget Z, no new dependency>
- Read the named files, `CLAUDE.md` and a sibling first; mirror the sibling.

## Pinned contracts (do NOT change)
- <live API, schema or public interface, exact shape>
- If the task needs one of these changed: STOP and report.

## Acceptance criteria (testable)
- Given <…> when <…> then <…>.

## Verification & done
- <the exact tests, lint and types; the screen to open; other languages, right-to-left, dark mode when they apply>

## Open questions
- <unknown> — <who can answer> — <what the run should assume until then, or "stop">

<the class's own sections>
```

Leave out *Pinned contracts* when nothing outside depends on it. State what and how to accept it, never the diff.

## 4. Try to break it

Read it as the command that has to run it. `heavy`: one fresh read-only `Task` agent does this instead, told to refute the prompt with every
claim it could not act on. Fix what it finds; do not only list it.

- A criterion with no scope item, or a scope item with no criterion. A state with no data source, a field with no validation, a write with no
  answer to "what if it runs twice".
- Two sections that contradict. An objective nobody could observe ("make it good").
- **A guess written as a fact.** Every name, path, component and code shape was read in a file. Not confirmed: one placeholder with
  `// confirm against <file>`, and an open question. Never two shapes for one thing.
- **A hedge left in the body** ("verify", "likely", "if X"): move it to *Open questions*. None left: say what you checked. With `--interview`,
  only `DEFERRED` rows belong there.
- One spelling per name everywhere. No `<placeholder>`, broken word, doubled mark or repeated line left.

## 5. Save, show, stop

1. Save to `ai/prompts/<YYYYMMDD>-<slug>.md`; `new-project` saves to `ai/ideas/<YYYYMMDD>-<slug>.md`, where `/scaffold-project` reads it.
   Never write a secret or a customer's data into it. An older prompt on the same thing: name it.
2. Print the whole prompt, what is still open, then ask once: **"Ready to run?"** A correction: apply it, run § 4 again, ask again. "stop": it
   stays saved. `--no-prompt`: no question, and say that it was skipped.
3. Add one line to `ai/dynamic/changelog.md` when that file exists: `prompt refined: <slug> (<class> → /<cmd>)`.

```
## /refine-prompt — <slug>

Class:   <class> · <weight> · <second class that also fitted, or none>
Checked: <n> criteria, each with its scope item · <n> open questions · <anything still weak>
File:    ai/prompts/<date>-<slug>.md
Run:     /<command> ai/prompts/<date>-<slug>.md
```

A command that takes words, not a path: say "paste the prompt body". The person types the `Run:` line; this command ends here.
