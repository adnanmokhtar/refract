---
description: "Runs ONE tracker card end to end (understand, plan, build, review) and writes its status back. Only when the input IS a card: a Trello, Jira, Linear or GitHub URL, a key, 'next'; also add, refine, status. A known change: /add-feature or /fix-bug."
compatibility: Requires a task-provider MCP in .mcp.json (used first) or that provider's credentials in .env; halts only when neither works. Write-back only moves a card forward or comments.
kind: command
pack: orchestration
version: 2.1.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Skill, Task]
---

# /task <ref> | plan <ref> | refine | add <source> | status | next --drain [--path=full] [test word] [«من غير كومنت»]

Understand, plan, code, one review. **This page is all a card needs.** The rest:
[`task-full.md`](../templates/snippets/task-full.md) (`.claude/templates/snippets/`, else `~/.claude/templates/snippets/`);
open only the section the call needs:

| The call | Read there |
|---|---|
| several cards, `next --drain` | § *Drain mode*: a session per card, each on this page |
| `add <source>` · `status` | § *Add mode* · § *Status mode* |
| a card's user story | [`user-story.md`](../templates/snippets/user-story.md) alone |
| an unknown field of `.claude/task-flow.json` · a refused push or comment | § *Board flow* · § *Phase 5* |
| `--path=full` / «المسار الكامل», on a person's word | all of it |

## 1. One file per card

The refine starts it (`ops-local/refine/<key>/brief.md` in the main checkout, shared by `task-briefs.py`); the build moves it to the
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
- Places: <every place, found by searching the code>
- Roles: <who meets it, what each may do>
- Design file: <read by element, or none>

## Before the code
- Goal: <what it is for, and what the ask as written would miss>
- Better: <what its specialist would change or refuse; where else it is true; or "as asked: <why>">
- Home: <each rule → the one place it lives, `path`, and its readers; replacing a check: what the old one left out>
- Cases: <twice, edit, copy, partial, cancel, return, refused, failed half way, two at once, old records, each kind, other country, not loaded: each → what happens, or why it cannot>
- Cost: <reads added; what grows with data>
- Access: <who may; what another tenant gets>
- Simplest: <what is reused; new layer or package: why>
- Like: <new file → its sibling>

## Questions
- Q1 <the question> → <the answer> (the <role> <YYYY-MM-DD>)

## Plan
1. [ ] <step>

## Tried
- <money only: a later case> → `<its test>`, or cannot happen: <why>

## Review
- code-reviewer: <n> found, <n> fixed
- app-tester: <n> found, <n> fixed, walked <n> of <n>, played <n>

## Before production
None: <why>

## What happened
For the user: <what changed>
Notes: <each choice you made alone → if wrong: its cost; or none>
Time: <`card-file.py times <file>`>
Rules: <the rule changed, in `ai/business-rules.md`>, or none changed: <why>; <n> still true
Came back: no
```

A line-sized card needs only the header, `Done when`, `What happened`.

## 2. Size, then sensitivity: two questions

**Size is what the change reaches**, never its line count.

| | What it is | Before the code | Who reads it after |
|---|---|---|---|
| line | a text, a colour, a clear condition | nothing | nobody: you try it |
| small | one known place | `Goal`, `Better`, `Home`, its `Cases`, a read's `Cost`, a short plan | you; money, access or schema: its specialist alone; a screen: `ux-reviewer`; `app-tester` uses it |
| medium | one feature in several places | every section down to the plan; `plan-critic` reads them | `code-reviewer`; `ux-reviewer` when a screen changes; `app-tester` |
| large | a system, or a rule that meets many others | the same, in slices that each work alone | as medium, with two `code-reviewer`s and a screen's `ui-reviewer` |

**Sensitivity is separate:** a figure of money, to who may do what, or to the database's shape is
`Sensitive: money — <which figure>` (or `permission`, `schema`), read by `domain-model-auditor`,
`security-auditor`, `schema-reviewer`. A label on a money screen is `none`. It grew: the next size.

## 3. Understand (the refine)

1. Read the card, each comment (the newest wins) and attachment, its area's rules. Calls: [`task-providers.md`](../templates/integrations/task-providers.md).
2. **A fault: see its cause happen first;** the card's reason is a guess. Name the thing: "X is a kind of Y, differing only in Z". Search the code for every place Y appears: screens, portals,
   reports, statistics, prints, exports, messages, the API. Fill `Done when` and `Where it reaches`. **Cards fail
   here:** a missed place, role, design file or second action.
   Where `.claude/testing.json` has `touches`: `## What it touches`, then `Asked:` with
   the files, classes and fields it changes in backticks, and `card-file.py touches <file>`; answer each line it writes.
3. A gap the definition, a rule or a precedent settles: write it. A technical choice is yours. Only a business rule nothing settles, in any file the product owner sent, is a question, after
   two readers tried it ([`study-before-build.md`](../templates/snippets/study-before-build.md) § 6). All at once, on the card,
   under «أسئلة» / «Questions»: today, an example with numbers, the options, the one you recommend. The card waits in `waitIn`.
4. **Think as its specialist, not its typist** (`Goal`, `Better`). A better technical way: take it. A better business way: a
   question with your opinion. What the goal does not need is named, never built.

`refine` does this for every card of the pick lists, no code, and lists: ready, and waiting on whom.
`plan <ref>` stops after § 4's step 1.

## 4. Plan and build

1. Cut the branch and its worktree (`git` in `task-flow.json`), move the card to `start`, move the file in. A refined
   file is not studied again: open the places it names.
   **`Before the code`:** one home for each rule; each case that applies is a line of `Done when`.
   `card-file.py ready <file>` says what is open, its kind's questions, the rules, the room left: answer them now.
   Write the first tests while `plan-critic` reads it. Commit the file alone, then code; `askPolicy.plan` `approve` waits for an OK.
2. The test first: it fails for the reason the card gives. A replaced rule: change the older tests that hold it. Then the least code that passes, as its sibling does. A test that
   waits (screen, timer, queue) must pass three times running. Tick and commit.
   Pieces side by side: [`agent-fanout.md`](../templates/snippets/agent-fanout.md) § *Builders*.
3. While coding run only the test in hand. The whole-tree rules run alone when the first slice's files exist, the rest once the code is whole, each once, in the background while you go on: `.claude/testing.json` `card`, else the touched
   packages' types, the touched files' lint and tests, and the whole-tree rules. What passed never runs again until its code changes. The wider suite runs once, on the joined cards.
4. Committed: start the app (`app` in `.claude/testing.json`) in the background.

## 5. One review

**Money: `Tried` first**, each later case on the record read back. `card-file.py tried <file>` passes before a reader is sent.

Send the readers `card-file.py team` names, once, with the file, the diff and the results. Who holds it all
(none named: you) answers: is each line of `Done when` built, in every place and for every role; does its test
fail without it; what place, case or cost is missed; is input trusted; what is unasked? **`app-tester` closes the card:** with
them every time above a line, a server-only change too.

**Nobody stands waiting.** Once the checks are in, fix the readers' findings while the tester walks; start the app again only after it.
One round, its findings too. Then check again; medium and large, one `code-reviewer` reads the fixes. A line per reader in `Review`.

## 6. Close

1. Fill `What happened`. What a customer or a saved figure would meet goes under `Before production` (table:
   [`task-file.md`](../templates/snippets/task-file.md)). `python3 .claude/scripts/card-file.py check <file> --base=<branchFrom>`
   passes. **A card leaves no tail:** it names each part the code reaches and the card does not:
   changed too, with its line, or stands, with why.
2. Push, one PR per `prTo` target, the card's link in it. Several onto one target: `join-cards.py <target> <branch>…`. Post «طريقة التست» / «How to test»: where it can be
   tried, numbered steps, what should happen, «مش في الجولة دي» first when something was left out. Move it to `review`; never merge, never to Done.
3. Tell the person: what changed, those choices, what waits.

**A tester's remark is a report, not an order.** See it first: the page, the record, the line of `Done when` it
breaks. It breaks one: fix it, `Came back: <n> — <what was missed> → <what now holds it>`, same branch and PR. It breaks none (wrong page, card
misread): no code; the right steps and the record go on the card, back to `review`. It asks for something new:
a question for the product owner.

**Stop only for** real harm outside the card, or a question nothing answers: build the rest. Database changes, merges and releases are the person's.
