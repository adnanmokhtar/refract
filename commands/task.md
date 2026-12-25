---
description: Execute ONE tracker item end to end, close it against its requirement list, and write its status back. Trigger only when the input IS a task reference — a Trello, Jira, Linear or GitHub URL, an issue key such as PROJ-123, or 'next' — as in 'do this card' or 'grab the next ticket and start'. 'next --drain' works the pick lists until empty, a session per card; 'add <file>' files new cards. Not when the change is already known — call /add-feature or /fix-bug directly.
compatibility: Requires a task-provider MCP in .mcp.json OR that provider's credentials in .env. A healthy MCP is used first; on 401 or a missing MCP it falls back to the provider's REST API over the .env creds, and it halts only when neither exists. Several providers configured plus an ambiguous ref costs one question. Write-back only moves a card forward or comments — it never deletes or downgrades.
kind: command
pack: orchestration
version: 2.0.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Skill, Task]
---

# /task <ref> | plan <ref> | refine | add <source> | status | next --drain [--path=full] [test word] [«من غير كومنت»]

Understand, plan, code, one review. **This page is all a card needs.** The rest of the command is
[`task-full.md`](../templates/snippets/task-full.md) (`.claude/templates/snippets/`, else `~/.claude/templates/snippets/`);
open only the section named here, when the call needs it:

| The call | Read there |
|---|---|
| several cards, `next --drain` | § *Drain mode*: a session per card, each on this page |
| `add <source>` · `status` | § *Add mode* · § *Status mode* |
| a card's user story | [`user-story.md`](../templates/snippets/user-story.md) alone |
| a field of `.claude/task-flow.json` you do not know · a push or a comment that was refused | § *Board flow* · § *Phase 5* |
| `--path=full` / «المسار الكامل», only on a person's word | all of it: every stage, the whole panel |

## 1. One file per card

Written once, it grows; no study, design or review file beside it. The refine
starts it (`ops-local/refine/<key>/brief.md` in the main checkout, shared by `task-briefs.py`); the build moves it to the
card's branch as `taskFile` (`.claude/task-flow.json`, else `ai/tasks/<key>.md`) and leaves in `brief.md` one line that
names the file and the `branch:`. In the repository's language, a role for a person, no customer data.

```markdown
# <key> — <title>

Card: <link>
Size: small — <why>
Sensitive: none
Branch: <branch>
Started: <YYYY-MM-DD HH:MM>

## Done when
1. [ ] <what must be true, as the card means it>      built: 1. [x] … — `<its test>`

## Where it reaches
- Places: <every place this thing appears, found by searching the code>
- Roles: <everyone who meets it, and what each may do>
- Design file: <read element by element, or none>
- Second action: <edit it, repeat it, cancel it, do it twice>

## Questions
- Q1 <the question> → <the answer> (the <role> <YYYY-MM-DD>)

## Plan
1. [ ] <step>

## Review
- code-reviewer: <n> found, <n> fixed

## Before production
None: <why>

## What happened
For the user: <what changed>
Notes: <what differed from the plan and why, or none>
Time: <`card-file.py times <file>`>
Came back: no
```

A line-sized card needs only the header, `Done when`, `What happened`.

## 2. Size, then sensitivity: two questions

**Size is what the change reaches**, read from the code: how many places, rules, roles and actions. Never its line
count or a file's name.

| | What it is | Before the code | Who reads it |
|---|---|---|---|
| line | a text, a colour, a clear condition | nothing | nobody: you try it |
| small | one known place | a plan of a few lines | `code-reviewer` |
| medium | one feature in several places | `Where it reaches`, the plan | `code-reviewer`; `ui-reviewer` when a screen changes |
| large | a system, or a rule that meets many others | the same, cut in slices that each work alone; `plan-critic` reads it | as medium, with two `code-reviewer`s: named areas, and every other file |

**Sensitivity is separate.** Does the change alter a figure of money, who may do what, or the database's shape? Only
then `Sensitive: money — <which figure>` (or `permission`, `schema`) and one more reader: `domain-model-auditor`,
`security-auditor`, `schema-reviewer`. The card gets no bigger. A label on a money screen is `none`.

Decide after reading the code; the person changes it with a word. A card that turns out bigger
while you build takes the next size: add what is missing.

## 3. Understand (the refine)

1. Read the card, every comment (the newest word wins) and every attachment, and the project's rules for its area. Credentials:
   `.env`; the provider's calls in [`task-providers.md`](../templates/integrations/task-providers.md).
2. Name the thing: "X is a kind of Y, differing only in Z". Search the code for every place Y appears. Fill
   `Done when` and `Where it reaches`. **This is where cards fail:** of 36 sent back, 31 had missed a place, a role,
   the design file or a second action.
3. A gap: the definition, today's rules or a precedent settles it → decide it and write it. A technical choice is
   yours. Only a business rule nothing settles is a question, and only after looking for its answer in every file
   the product owner sent. All of them at once, on the card, under «أسئلة» / «Questions»: what happens today, an example with
   numbers, the options, the one you recommend. The card waits in `waitIn`.

`refine` does this for every card of the pick lists while the person is there, writes no code, and ends with a short list: ready,
and waiting on whom. `plan <ref>` goes on to § 4 and stops.

## 4. Plan and build

1. Cut the branch and its worktree (`git` in `task-flow.json`), move the card to `start`, move the file in. A file from the
   refine is not studied again: open the places it names, and write the `Plan` on today's code. Commit the file alone, before any
   code (`card-file.py ready <file>` says what it lacks). Show the plan in the chat and go on; stop for an OK only when `askPolicy.plan` is `approve`.
2. The test first: it fails for the reason the card gives. A rule is replaced: search the older tests that hold the old one and change them here. Then the least code that passes, as its sibling does.
   Tick each step in the file as it is done, with what you noticed. Commit as you go.
   Slices built side by side: each builder writes code and tests and hands over; you run the one check below when all are in
   ([`agent-fanout.md`](../templates/snippets/agent-fanout.md) § *Builders of one change write*).
3. While coding run only the test in hand, never an older suite. The project's whole-tree rules run once more, alone, when the first slice's files exist. Type check, lint and the card's own tests run once, when the code is whole, in the background: the project's one command (`.claude/testing.json` `card`), else the touched
   packages' type check, the touched files' lint and tests, and the project's whole-tree rules. The wider suite runs once, on all the ready cards joined, or when the person says test.
4. Walk the card's own steps, gaps and second actions in the running app as its user, also when only the server changed: an open screen or
   its refresh button may show the old. Keep pictures.

## 5. One review

Send the readers of § 2 together, once, with the file, the diff and the results. They run no suite. `code-reviewer`
answers: is each line of `Done when` built, in every place and for every role the file names; does its test
fail without it; what place did the file miss; can it lose data, do a thing twice, or show one tenant another's; does it trust
anything a user sends; does it slow down as the data grows; does it sit where its siblings sit; was
anything changed that nobody asked for?

Fix what matters together, run the checks once more, and let one `code-reviewer` look at the fixes, once. Something important still
there is fixed and said in `Notes`; no third reading. Write one line per reader in `Review`.

## 6. Close

1. Fill `What happened`. What a customer or a saved figure would meet goes under `Before production` (its table:
   [`task-file.md`](../templates/snippets/task-file.md)). `python3 .claude/scripts/card-file.py check <file> --base=<branchFrom>`
   passes (`~/.claude/scripts/` where the project has no copy); the hook runs the same check before the PR.
2. Push, one PR per `prTo` target, the card's link in it. Several cards go onto an integration target by one
   command, run again until it ends: `join-cards.py <target> <branch>…`. Post «طريقة التست» / «How to test» on the card: numbered steps in the
   product, what should happen, and «مش في الجولة دي» first when something was left out. Nothing technical on the card. Move it to `review`; never merge, never to Done.
3. Tell the person in their language, short: what changed, the time, what waits for them.

A card that comes back: `Came back: <n> — <what was missed>` in the same file, the fix on the same branch and PR.

**A fault in the way of working** is fixed when met, with its siblings, in the tool or page that let it happen.

**Stop only for** real harm outside the card, or a question nothing answers; then hold that piece alone and build the
rest. A database change, a merge and a release are the person's.
