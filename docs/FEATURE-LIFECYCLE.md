# Feature Lifecycle Playbook

How a product or a feature goes from an idea to shipped, and which command does each step. What each command does and its flags: [`COMMANDS.md`](COMMANDS.md).

---

## Scenario A — New project (greenfield)

```
1. /refine-prompt "<idea>"        → ai/ideas/<date>-<slug>.md
2. /scaffold-project <that file>  → a project that runs, with a starter design system
3. /setup-project --create        → its commands, rules and knowledge folder (you type it)
4. /art-direct --reimagine        → optional, frontend: a look of its own
5. every feature                  → Scenario B
```

- Step 2 stops for you three times: the stack, the architecture and look, the plan. It ends by printing step 3.
- Step 4 needs screens to look at and the goals written down (`ai/project-goals.md`, `ai/users-and-personas.md`), so it comes after the project runs. It shows three directions, you approve one, and it builds it: the tokens first, then each screen with `/redesign`, then `/polish`. `--plan` stops at the design, `--yes` skips the approval, `--canvas` draws the directions.
- You are not sure whether the look is wrong or only one page? `/design-first <scope>` finds out and sends you to the right command.

A repo that already has code starts at `/setup-project`.

## Scenario A2 — Completing an unfinished project

```
1. /roadmap [--goal "…"]   → ai/roadmap/plan.md: what is missing, in phases. Changes no code
2. read the plan
3. /roadmap --build        → builds one phase, then stops for your review. Repeat
4. /roadmap                → looks again, until nothing is missing
```

It looks for stubs, parts that are not connected, features one entity has and its sibling lacks, promises in the docs, what products of this kind always have, and flows that end nowhere. Every row cites a `file:line`.

---

## Scenario B — New feature in an existing project

**Start by how clear the request is**

| You have | Command | You get |
|---|---|---|
| a rough business idea | `/analyze-task "<idea>"` | user stories and a spec in `specs/`; then `/add-feature specs/<file>` |
| one line | `/expand-task "<brief>"` | a full task and the command to run next |
| a clear feature | `/add-feature "<what>"` | the feature, built and reviewed |
| one part only | `/add-module`, `/add-endpoint`, `/add-page`, `/add-component`, `/add-crud-page`, `/add-screen` | that part |
| a bug | `/fix-bug "<what is wrong>"` | the cause, a test, the fix everywhere the fault appears |
| a card | `/task <ref>` | Scenario C |
| no idea which | `/do "<anything>"` | a small change done there, or the right command |

**What `/add-feature` does**

1. **Understands.** Is it a feature at all? What is it a kind of, and where does that thing already appear? It exists already: it extends it. The project's own neighbours decide the shape.
2. **Sizes it by what it reaches.** The work before the code and the number of readers follow the size:

   | Size | What it is | Before the code | Read by |
   |---|---|---|---|
   | line | a text, a colour, a clear condition | nothing | nobody; it is tried |
   | small | one known place | the home of its rule, its cases, a short plan | one code reviewer |
   | medium | one feature in several places | the places, the reviewer's questions answered, the plan; a critic reads them | the same, and a UI reviewer when a screen changes |
   | large | a system, or a rule that meets many others | the same in slices | the same, once, on the whole |

   A changed figure of money, permission or database shape adds one more reader at any size.
3. **Asks once.** Only a business rule that nothing written settles is a question, and all of them come before the code. A new package or service is a decision card, never a silent install.
4. **Builds**, the test first, then tries it as its user would.
5. **Is reviewed once**, by someone else, and fixes what matters.
6. **Closes** its one file (`ai/tasks/<key>.md`): what was asked, where it reaches, the plan, the review and what to know before production.

A merge, a release, live data and money moved are always yours.

### The full path

On your word only (`--path=full`, `--tier=T<n>`, or `--resume=<run-id>`), the same command runs with a run folder, a locked contract and human gates. `risk-tier.py` picks the tier and only ever raises it:

| Tier | When | What runs |
|---|---|---|
| **T0** | docs, a comment, configuration with no effect at run time | a direct edit and the checks |
| **T1** | nothing stronger | a short requirement list, the tests written first and locked, one code reviewer, the verifier |
| **T2** | data is written, or a screen changes | requirements, design, a locked contract, one writer at a time, reviewers side by side, the verifier |
| **T3** | money moved, sign-in and roles, personal data, tenant isolation, a migration on a full table, CI, a breaking API | the same, with a threat model, hidden tests and four human gates |

The gates: H1 the requirements, H2 the design and plan, H3 each step that cannot be undone, H4 the merge. All details: [`add-feature-full.md`](../templates/snippets/add-feature-full.md).

**When any run stops for you** is one project setting, `askPolicy`: [`REFERENCE.md`](REFERENCE.md#when-a-run-asks-you-askpolicy).

---

## Scenario C — A card from the board (`/task`)

```
/task refine      → every waiting card studied; open questions posted on the cards. No code
/task <card>      → one card: understood, planned, built, reviewed, a pull request, "How to test"
/task status      → what is done, waiting, stuck
/merge-to <branch> → the ready pull requests, checked together
```

A card has one file and one review, with the same sizes as above. `card-file.py check` must pass, and a hook runs it again when the pull request opens and when the card moves to review. The card ends in review: a person merges, releases and marks it Done.

Several cards in one call run in a session each, two at a time; `--here` keeps them in this one.

`/task <card> --path=full` sends the card down the full path and keeps a run record that is checked against git and against each reviewer's own output: [`card-run-record.md`](../templates/snippets/card-run-record.md).

---

## Plan, build, verify

When the one who plans is not the one who builds:

```
/<command> "..." --plan   → .claude/plans/<file>.md
/execute-plan <file>      → builds it, then checks it
/verify-plan <file>       → compares the code with the plan
```

The plan file works in any tool. Which commands take `--plan`: [`plan-flag.md`](../templates/snippets/plan-flag.md).

## After the feature

| Command | For |
|---|---|
| `/review-changes` | a verdict on the diff before you merge |
| `/ship` | commit, push, pull request |
| `/deploy-stage`, `/release`, `/rollback-deploy` | staging, production in steps, the way back. You type them |
| `/audit`, `/optimize`, `/polish`, `/align` | the whole project: what is wrong, its structure, its finish, its rules |
| `/learn-from-task`, then `/eval` | keep what was learned; check it still helps |
| `/review-workflow` | after a week or two of cards: what was slow or came back, and the fix |

## In other AI tools

`/setup-project-adapters` carries the project's commands to the other tools. What each tool can and cannot do is in the `tool-parity.md` it installs (`ai/references/`). Work that needs several agents at once runs one after another there, or through the scripts in [`REFERENCE.md`](REFERENCE.md#running-a-ledger-with-another-tool).
