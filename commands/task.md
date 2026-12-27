---
description: Execute ONE tracker item end to end, close it against its requirement list, and write its status back. Trigger only when the input IS a task reference — a Trello, Jira, Linear or GitHub URL, an issue key such as PROJ-123, or 'next' — as in 'do this card' or 'grab the next ticket and start'. 'next --drain' works the pick lists until empty, a session per card; 'add <file>' files new cards. Not when the change is already known — call /add-feature or /fix-bug directly.
compatibility: Requires a task-provider MCP in .mcp.json OR that provider's credentials in .env. A healthy MCP is used first; on 401 or a missing MCP it falls back to the provider's REST API over the .env creds, and it halts only when neither exists. An ambiguous ref costs one question. Write-back only moves a card forward or comments — it never deletes or downgrades.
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

No study, design or review file beside it. The refine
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
- Places: <every place it appears, found by searching the code>
- Roles: <who meets it, and what each may do>
- Design file: <read by element, or none>

## Before the code
- Home: <each rule → the one place it lives, `path`, and its readers>
- Cases: <twice, edit, copy, partial, cancel, return, refused, failed half way, two at once, old records, each kind, other country, not loaded: each → what happens, or why it cannot>
- Cost: <reads added; what grows with the data>
- Access: <who may; what another tenant gets>
- Simplest: <what is reused; any new layer or package, and why>
- Like: <new file → its sibling>

## Questions
- Q1 <the question> → <the answer> (the <role> <YYYY-MM-DD>)

## Plan
1. [ ] <step>

## Tried
- <money only: a later case> → `<its test>`, or cannot happen: <why>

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

**Size is what the change reaches**, read from the code: how many places, rules, roles and actions, never its line count.

| | What it is | Before the code | Who reads it after |
|---|---|---|---|
| line | a text, a colour, a clear condition | nothing | nobody: you try it |
| small | one known place | `Home`, its own `Cases`, a plan of a few lines | `code-reviewer` |
| medium | one feature in several places | every section down to the plan; `plan-critic` reads them | `code-reviewer`; `ui-reviewer` when a screen changes |
| large | a system, or a rule that meets many others | the same, cut in slices that each work alone | as medium, with two `code-reviewer`s: named areas, and every other file |

**Sensitivity is separate.** Does the change alter a figure of money, who may do what, or the database's shape? Only
then `Sensitive: money — <which figure>` (or `permission`, `schema`) and one more reader: `domain-model-auditor`,
`security-auditor`, `schema-reviewer`. A label on a money screen is `none`.

Decide after reading the code. It grew while you build: the next size.

## 3. Understand (the refine)

1. Read the card, every comment (the newest wins) and attachment, and the project's rules for its area. Credentials:
   `.env`; the provider's calls: [`task-providers.md`](../templates/integrations/task-providers.md).
2. Name the thing: "X is a kind of Y, differing only in Z". Search the code for every place Y appears. Fill
   `Done when` and `Where it reaches`. **This is where cards fail:** of 36 sent back, 31 had missed a place, a role,
   the design file or a second action.
   Where `.claude/testing.json` has `touches`: `## What it touches`, then `Asked:` with
   the files, classes and fields it changes in backticks, and `card-file.py touches <file>`; answer each line it writes.
3. A gap: the definition, today's rules or a precedent settles it → decide it and write it. A technical choice is
   yours. Only a business rule that nothing settles, in any file the product owner sent, is a question. All at once, on the card,
   under «أسئلة» / «Questions»: today, an example with numbers, the options, the one you recommend. The card waits in `waitIn`.

`refine` does this for every card of the pick lists, no code, and ends with a list: ready, and waiting on whom.
`plan <ref>` goes on to § 4 and stops.

## 4. Plan and build

1. Cut the branch and its worktree (`git` in `task-flow.json`), move the card to `start`, move the file in. A file from the
   refine is not studied again: open the places it names, and write the rest on today's code.
   **`Before the code` answers the reviewer's questions first:** search each rule by what it does; one home, never a second copy; each case that
   applies is a line of `Done when`; one word where nothing applies.
   `card-file.py ready <file>` says what is open and shows the project's rules on its files and the room left: plan the split now.
   On medium and large `plan-critic` reads it next. Commit the file alone, then code. Show the plan; stop when `askPolicy.plan` is `approve`.
2. The test first: it fails for the reason the card gives. A rule is replaced: change the older tests that hold it here. Then the least code that passes, as its sibling does.
   Tick and commit as you go.
   Slices, or pieces that need nothing of each other, side by side: [`agent-fanout.md`](../templates/snippets/agent-fanout.md) § *Builders of one change write*.
3. While coding run only the test in hand. The project's whole-tree rules run alone when the first slice's files exist. When the code is whole, once, in the background: the project's one command (`.claude/testing.json` `card`), else the touched
   packages' type check, the touched files' lint and tests, and the whole-tree rules. The wider suite runs once, on the joined cards, or on the person's word.
4. Walk the card's steps and cases in the running app as its user, a server-only change too. Keep pictures.

## 5. One review

**Money: `Tried` first**, each later case on the record read back; "unchanged" is no answer. `card-file.py tried <file>` passes before a reader is sent.

Send the readers of § 2 together, once, with the file, the diff and the results; they run no suite. `code-reviewer`
answers: is each line of `Done when` built, in every place and for every role; does its test
fail without it; does the code do what `Before the code` says, line by line; what place, case or cost did the file miss;
does it trust a user's input; what did nobody ask for?

Fix what matters together, run the checks again; one `code-reviewer` reads the fixes, once. One line per reader in `Review`.

## 6. Close

1. Fill `What happened`. What a customer or a saved figure would meet goes under `Before production` (table:
   [`task-file.md`](../templates/snippets/task-file.md)). `python3 .claude/scripts/card-file.py check <file> --base=<branchFrom>`
   passes (`~/.claude/scripts/` where the project has no copy); the hook runs the same check before the PR.
2. Push, one PR per `prTo` target, with the card's link. Several cards onto one target, run again until it ends: `join-cards.py <target> <branch>…`. Post «طريقة التست» / «How to test» on the card: numbered steps in the
   product, what should happen, «مش في الجولة دي» first when something was left out; nothing technical. Move it to `review`; never merge, never to Done.
3. Tell the person, short, in their language: what changed, the time, what waits.

A card that comes back: `Came back: <n> — <what was missed>`, same file, branch and PR.

**A fault in the way of working** is fixed when met, in its tool or page.

**Stop only for** real harm outside the card, or a question nothing answers: hold that piece, build the rest. Database changes, merges and releases are the person's.
