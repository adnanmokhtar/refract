---
description: Build a feature in any stack from one page — understand, plan, test first, code, one review, sized line, small, medium or large. The tiered run (locked contract, human gates, verifier) opens on --path=full or --resume. Not for bugs (/fix-bug) or refactors (/refactor).
kind: command
pack: delivery
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-feature <description | specs/<file> | Spec-ID> [--lane=<lane>[,<lane>]] [--yes] [--plan] [--test=<level>] [--path=full] [--tier=T<n> --reason="…"] [--resume=<run-id>]

The path a card takes in `/task`. **This page is all a normal feature needs.** The tiered run is
[`add-feature-full.md`](../../../snippets/add-feature-full.md). Look first (`ls ai/runs .claude/locks`); open it only when:

| The call | Read there |
|---|---|
| a person asked for it: `--path=full`, `--tier=`, «المسار الكامل» | all of it |
| `card=` and `record=`: a card `/task` sent on the full path, which keeps its [`card-run-record.md`](../../../snippets/card-run-record.md) | all of it |
| `--resume=<run-id>`, or a run already there for this ask (`acceptance.json` `source`) | P0 step 5, then on from where it stopped |

Never open a run on your own judgement. Large or sensitive: say that the full path exists, and go on.

## 1. One file per feature

`taskFile` in `.claude/task-flow.json`, else `ai/tasks/<key>.md`; with no card the key is `<YYYY-MM-DD>-<slug>`. Nothing
else is written beside it. In the repository's language, a role for a person, no customer data. A line-sized ask with no
card has no file: one line in `ai/status.md`.

```markdown
# <key> — <title>

Card: <link, or none>
Size: small — <why>
Sensitive: none
Branch: <branch>
Started: <YYYY-MM-DD HH:MM>

## Done when
1. [ ] <what must be true>      built: 1. [x] … — `<test>`

## Where it reaches
- Places: <every place it appears, found by searching the code>
- Roles: <who meets it, and what each may do>
- Design file: <read element by element, or none>

## Before the code
- Home: <each rule → the one place it lives, `path`, and who reads it there>
- Cases: <twice, edit, copy, partial, cancel, return, refused, failed half way, two at once, old records, each kind, other country, not loaded: each → what happens, or why it cannot>
- Cost: <the reads it adds, and what grows with the data>
- Access: <who may do it, and what another tenant gets>
- Simplest: <what is reused; any new layer, package or abstraction, and why>
- Like: <each new file → the sibling it is written like>

## Questions
- Q1 <question> → <answer> (the <role> <YYYY-MM-DD>)

## Plan
1. [ ] <step>

## Review
- code-reviewer: <n> found, <n> fixed

## Before production
None: <why>

## What happened
For the user: <what changed>
Notes: <what differed from the plan, or none>
Time: understand <n> · code <n> · after <n>
Came back: no
```

## 2. Size, then sensitivity

**Size is what the change reaches**, never its line count.

| | What it is | Before the code | Who reads it |
|---|---|---|---|
| line | a text, a colour, a clear condition | nothing | nobody: you try it |
| small | one known place | `Home`, its own `Cases`, a plan of a few lines | `code-reviewer` |
| medium | one feature in several places | every section down to the plan; `plan-critic` reads them | `code-reviewer`; `ui-reviewer` when a screen changes |
| large | a system, or a rule that meets many others | the same, in slices that each work alone | as medium, with two `code-reviewer`s: named areas, and every other file |

**Sensitive** only when it alters a figure of money, who may do what, or the database's shape: `money — <which figure>`,
`permission — …`, `schema — …`, and one more reader: `domain-model-auditor`, `security-auditor`, `schema-reviewer`.
A label on a money screen is `none`.

`python3 .claude/scripts/risk-tier.py --request="<the ask verbatim>" --json`: say its tier and trigger in one line, and look
again at `Sensitive`. It opens no run. It grew while you build: take the next size, redo nothing.

## 3. Understand

1. **Is it a feature?** A bug → `/fix-bug`; the look of what exists → `/enhance-ui` when installed, else `/polish`; drift →
   `/align`; an audit → its command. Say so and stop, unless told to go on.
2. **A spec** (`specs/<file>` or a Spec-ID) is the contract: read it whole. Each criterion, access rule, sensitive field,
   budget, signal, rollout step and success metric is a line of `Done when`, with its id. Its open questions are settled
   before code. `Spec: <Spec-ID>` goes in the file, commit and PR.
3. **Name the thing:** "X is a kind of Y, differing only in Z". Search by what it does, not its name. It exists already →
   extend it. Find every place Y appears and fill `Where it reaches`; where `.claude/testing.json` has `touches`, name what
   changes after `Asked:` under `## What it touches` and answer each line `card-file.py touches <file>` prints.
4. **Read two siblings and the project's rules for the area**, and copy their shape: path, names, errors, client, tests. No
   sibling → the lane skill (`--lane`, else the ask's): `.claude/skills/lane-<backend|frontend|mobile>/SKILL.md`. A payment,
   webhook, outside call, event or new table → `lane-backend` § *Step 2* alone.
5. **`Before the code`** answers what the reader would ask after it: one home for each rule, found by what it does, never a second
   copy; each case that applies is a line of `Done when`; a word is enough where nothing applies.
   **A sibling settles shape, never a guarantee.** These too are lines of `Done when`:
   - money is whole minor units with its currency, never a float;
   - a list is paged, an outside call has a timeout, no secret or personal data is in a log;
   - a screen has its loading, empty and error states, labels, keyboard use and every language;
   - a card number or credential is held by its provider's reference, never stored.
6. **A gap:** the definition, today's rules or a precedent settles it → decide it and write it. A technical choice is yours.
   Only a business rule nothing settles is a question, all at once: today, an example with numbers, the options, the one
   you recommend. [`ask-policy.md`](../../../snippets/ask-policy.md) says when. Never answer one by assumption: hold its
   piece, build the rest.
7. A new package, service, store or layer is a decision card
   ([`decide-before-change.md`](../../../snippets/decide-before-change.md) § 1, § 8), never a silent install.

## 4. Plan and build

1. Cut the branch and its worktree (`git` in `task-flow.json`); never build on the default branch. Write the `Plan`;
   `card-file.py ready <file>` says what is open and shows the project's rules on its files, with the room left. On medium and
   large `plan-critic` reads the file before the code. Commit it alone. Show the plan
   with `Done when`, go on; wait for an OK only when `askPolicy.plan` is `approve`. `--yes` skips that OK, never a question.
   **`--plan`** stops here: show the size, tier and file so far, written as [`plan-flag.md`](../../../snippets/plan-flag.md)
   says. Its run-folder steps for `/add-feature` are the full path's.
2. The test first, one per line of `Done when`, each refusal included: it fails for the reason asked. Then the least code
   that passes. Tick each step as it is done. Commit as you go.
   Slices built side by side: each builder writes its code and tests and hands over; you run the one check below when all are in
   ([`agent-fanout.md`](../../../snippets/agent-fanout.md) § *Builders of one change write*).
3. While coding run only the test in hand. The project's whole-tree rules run once more, alone, when the first slice's
   files exist: a rule met early shapes the rest, met at the end it is a second round. When the code is whole, once:
   `.claude/testing.json` `card`, else the touched packages' type check, the touched files' lint and tests and the
   whole-tree rules; with `python3 .claude/scripts/standards-check.py . --changed=<base>`, whose `OPEN` lines are fixed.
   `--test=<level>`: [`test-level.md`](../../../snippets/test-level.md). The wider suite is the release's.
4. Try it as its user. A screen is opened and its picture kept.
5. In the same commits: a changed business rule, in `ai/business-rules.md` and `ai/business-rules-history.md`; a new module,
   in `ai/modules.md`; a shared unit another command halted for, declared (`decide-before-change.md` § 10).

**A test is never bent to pass.** A locked test or contract is never edited, skipped, re-sealed or worked around, and
product code never looks for its test. An older test changes only where the ask changes what it pins, named in `Notes`.
A test that contradicts the ask, the spec or another test: stop that piece, build the rest, and end
`BLOCKED` with `SPEC_CONFLICT: <criterion> — <the requirement it contradicts> — <file:line>`. A person decides.

## 5. One review

Send the readers of § 2 together, once, with the file, the diff and the results; they run no suite. `code-reviewer`
answers: is each line of `Done when` built, in every place and for every role; does its test fail without it; does the code do
what `Before the code` says, line by line; which place, case or cost did the file miss; does it trust anything a user sends;
what changed that nobody asked for?

Fix what matters together, run the checks again, and let one `code-reviewer` read the fixes, once. A line per reader in
`Review`. A reader that is not installed is `UNREVIEWED(<axis>)`, naming `/setup-project --include=<pack>`, and
the feature is `INCOMPLETE`: never grade your own work.

## 6. Close

Fill `What happened`, and `Before production` with what a customer or a saved figure would meet
([`task-file.md`](../../../snippets/task-file.md)). `python3 .claude/scripts/card-file.py check <file> --base=<base>` passes.
Tell the person, short, in their language.

**Always a person's:** a merge, a release or deploy, a change to live data, deleted data, money moved.

## Output

```
/add-feature — <feature>   Status: COMPLETE | INCOMPLETE | BLOCKED (SPEC_CONFLICT) | NEEDS_INPUT
Size:    <size> — <why> · sensitive <none | what> · tier <T> (<trigger>)   Spec: <Spec-ID>
File:    <path> · done when <built>/<all>
Checks:  <command → result, or not run>
Review:  <reader: n found, n fixed> · UNREVIEWED(<axis>)
Waiting: <questions, conflicts, before production>
Next:    /ship (commit + PR) · a person merges
```

`COMPLETE` only when every line is built with a test that ran, the checks passed and the review is closed.
