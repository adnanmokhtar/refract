---
description: "Builds a feature in any stack from one page: understand, plan, test first, code, one review, by size. The tiered run (locked contract, human gates, verifier) opens on --path=full or --resume. Not for bugs (/fix-bug) or refactors (/refactor)."
kind: command
pack: delivery
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-feature <description | specs/<file> | Spec-ID> [--lane=<lane>[,<lane>]] [--yes] [--plan] [--test=<level>] [--path=full] [--tier=T<n> --reason="…"] [--resume=<run-id>]

**This page is all a normal feature needs.** The tiered run is
[`add-feature-full.md`](../../../snippets/add-feature-full.md). Look first (`ls ai/runs .claude/locks`); open it only when:

| The call | Read there |
|---|---|
| a person asked for it: `--path=full`, `--tier=`, «المسار الكامل» | all of it |
| `card=` and `record=`: a card `/task` sent on the full path, which keeps its [`card-run-record.md`](../../../snippets/card-run-record.md) | all of it |
| `--resume=<run-id>`, or a run already there for this ask (`acceptance.json` `source`) | P0 step 5, then on from where it stopped |

## 1. One file per feature

`taskFile` in `.claude/task-flow.json`, else `ai/tasks/<key>.md`; with no card the key is `<YYYY-MM-DD>-<slug>`. In the
repository's language, a role for a person, no customer data. A line-sized ask with no card has no file: one line in `ai/status.md`.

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
- Places: <every place, found by searching the code>
- Roles: <who meets it, what each may do>
- Design file: <read, or none>

## Before the code
- Goal: <what it is for, and what the ask as written would miss>
- Better: <what its specialist would change or refuse; where else it is true; or "as asked: <why>">
- Home: <each rule → the one place it lives, `path`, and its readers; replacing a check: what the old one left out>
- Cases: <twice, edit, copy, partial, cancel, return, refused, failed half way, two at once, old records, each kind, other country, not loaded: each → what happens, or why not>
- Cost: <reads added; what grows with data>
- Access: <who may; what another tenant gets>
- Simplest: <what is reused; new layer or package: why>
- Like: <new file → its sibling>

## Questions
- Q1 <question> → <answer> (the <role> <YYYY-MM-DD>)

## Plan
1. [ ] <step>

## Review
- code-reviewer: <n> found, <n> fixed
- app-tester: <n> found, <n> fixed, walked <n> of <n>, played <n>

## Before production
None: <why>

## What happened
For the user: <what changed>
Notes: <choices made alone → if wrong: cost; or none>
Time: understand <n> · code <n> · after <n>
Rules: <what changed in `ai/business-rules.md`>, or none changed: <why>
Came back: no
```

## 2. Size, then sensitivity

**Size is what the change reaches**, never its line count.

| | What it is | Before the code |
|---|---|---|
| line | a text, a colour, a clear condition | nothing; you try it, nobody reads it |
| small | one known place | `Goal`, `Better`, `Home`, its `Cases`, `Cost`, a plan |
| medium | one feature in several places | every section down to the plan; `plan-critic` reads them |
| large | a system, or a rule that meets many others | the same, in slices that each work alone |

**Sensitive** only when it alters a figure of money, who may do what, or the database's shape: `money — <which figure>`,
`permission — …`, `schema — …`. A label on a money screen is `none`.

`python3 .claude/scripts/risk-tier.py --request="<the ask verbatim>" --json`: say its tier, look
again at `Sensitive`. It grew: the next size.

## 3. Understand

1. **Is it a feature?** A bug → `/fix-bug`; the look of what exists → `/enhance-ui` when installed, else `/polish`; drift →
   `/align`; an audit → its command. Stop there.
2. **A spec** (`specs/<file>` or a Spec-ID) is the contract. Each criterion, access rule, sensitive field,
   budget, signal, rollout step and success metric is a line of `Done when`, with its id. Its open questions come
   first. `Spec: <Spec-ID>` goes in the file, commit and PR.
3. **Name the thing:** "X is a kind of Y, differing only in Z". Search by what it does; it exists already → extend it. Find every place Y appears (portals, reports, statistics, prints, exports, messages, the API) and fill `Where it reaches`; with `touches` in
   `.claude/testing.json`: `## What it touches`, `Asked:` with what changes in backticks, `card-file.py touches <file>`, each line answered.
4. **Read two siblings and the project's rules for the area**, and copy their shape. The facts of each field it touches first
   (`.claude/skills/<field>-facts/SKILL.md`: money, data, access, screens, outside-services), when they exist. No sibling → the
   lane skill (`--lane`, else the ask's): `.claude/skills/lane-<backend|frontend|mobile>/SKILL.md`. A payment, webhook, outside
   call, event or new table → `lane-backend` § *Step 2* alone.
5. **Think as its specialist** (`Goal`, `Better`). A better technical way: take it. A better business way: a question with your
   opinion. What the goal does not need is named, never built.
   **`Before the code`**: one home for each rule, never a second copy; each case that applies is a
   line of `Done when`.
   **A sibling settles shape, never a guarantee.** Lines of `Done when` too: money in
   whole minor units with its currency; a paged list; a timeout on an outside call; no secret or personal data in a log; a
   screen's loading, empty and error states, labels, keyboard and every language; a credential by its provider's reference.
6. **A gap** the definition, today's rules or a precedent settles: write it. A
   technical choice is yours. Only a business rule nothing settles is a question, after a second reader tried it
   ([`study-before-build.md`](../../../snippets/study-before-build.md) § 6), all at once: today, an example with numbers, the
   options, the one you recommend. [`ask-policy.md`](../../../snippets/ask-policy.md) says when. Build the rest.
7. A new package, service, store or layer is a decision card
   ([`decide-before-change.md`](../../../snippets/decide-before-change.md) § 1, § 8).

## 4. Plan and build

1. Cut the branch and its worktree (`git` in `task-flow.json`); never build on the default branch. Write the `Plan`;
   `card-file.py ready <file>` says what is open, its kind's questions, the rules. On medium and
   large `plan-critic` reads it while you write the first tests, beside `ux-designer` for a new page and `schema-architect` for a new table. Commit it alone. Wait for an OK only when `askPolicy.plan` is `approve`. `--yes` skips that OK, never a question.
   **`--plan`** stops here and shows the size, tier and file, as [`plan-flag.md`](../../../snippets/plan-flag.md) says.
2. The test first, one per `Done when` line, refusals included; one that waits (screen, timer, queue) passes three times. A new screen: [`compose-a-screen.md`](../../../snippets/compose-a-screen.md). Tick and commit as you go. Pieces side by side: [`agent-fanout.md`](../../../snippets/agent-fanout.md) § *Builders*.
3. While coding run only the test in hand. The whole-tree rules run alone when the first slice's
   files exist, the rest when the code is whole; each once, in the background while you go on; what passed is not run again until its code changes:
   `.claude/testing.json` `card`, else the touched packages' type check, the touched files' lint and tests and the
   whole-tree rules; with `python3 .claude/scripts/standards-check.py . --changed=<base>`, its `OPEN` lines fixed.
   `--test=<level>`: [`test-level.md`](../../../snippets/test-level.md). The wider suite is the release's.
4. Try the first door once.
5. In the same commits: a changed business rule, in `ai/business-rules.md` and `ai/business-rules-history.md`; a new module,
   in `ai/modules.md`; a shared unit a command halted for, declared (`decide-before-change.md` § 10).

**A test is never bent to pass.** A locked test or contract is never edited, skipped or worked around; product code never looks for its test. An older test changes only where the ask changes what it pins.
One contradicting the ask or another: stop that piece, build the rest, end
`BLOCKED`: `SPEC_CONFLICT: <criterion> — <the requirement it contradicts> — <file:line>`. A person decides.

## 5. The team, once

**Money fills `## Tried` first** (`- <later case> → <its test>`); `card-file.py tried <file>` passes.

Committed: start the app (`app` in `.claude/testing.json`) in the background. `python3 .claude/scripts/card-file.py team <file> --base=<base>` names the readers and
their files. Send them ([`change-team.md`](../../../snippets/change-team.md)). Who holds it all (none named: you) answers: is
each `Done when` line built, everywhere, for every role; does its test fail without it; what place, case, cost is missed;
what is unasked? `app-tester` uses the product: nothing closes without its line.

Once the checks are in, fix the readers' findings while the tester walks; start the app again only after it. One round. Then the checks, the tester's script and, medium or large, one `code-reviewer`, together. `Review` has a line each; a reader not installed is `UNREVIEWED(<axis>)` (`/setup-project --include=<pack>`), the feature `INCOMPLETE`.

## 6. Close

Fill `What happened`, and `Before production`: what a customer or a saved figure would meet
([`task-file.md`](../../../snippets/task-file.md)). `python3 .claude/scripts/card-file.py check <file> --base=<base>` passes. **A feature
leaves no tail:** it names each part the code reaches and the file does not: changed too, or stands, with why.
Tell the person, choices included.

**A person's:** a merge, a release, a change to live data, money moved.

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

`COMPLETE`: every line has a test that ran, the checks passed, the review is closed.
