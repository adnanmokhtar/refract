---
description: Merge open PRs into the branch a person names, after checking what they break together — migration order, conflicts, the tests the incoming diff reaches, an overlap review. Typed by a person only.
compatibility: Requires git and an authenticated `gh`, and PRs open against the target. Reads .claude/task-flow.json (git.branchFrom, git.prTo, git.conflictBranch) and .claude/testing.json (stage1, stage2) when present; runs the testing pack's coverage-gap skill and /walk-scenarios when they are installed.
kind: command
pack: orchestration
version: 2.0.0
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Skill, Task]
disable-model-invocation: true
---

# /merge-to <target> [<PRs, in numbers or words>] [--dry-run]

Each PR passed its own tests. What breaks only when they meet has no test, and nobody looks across PRs until they share a branch. This command looks,
then merges.

Typing it is the word to merge the PRs it names, and nothing else: not to deploy, not to run the full test, not to close another PR.

**No state file.** Every check reads `origin/<target>` as it stands now, so today's merge sees every earlier one, whoever made it. The whole run works in
worktrees outside the shared checkout, which is never switched.

Open [`merge-to-full.md`](../templates/snippets/merge-to-full.md) (`.claude/templates/snippets/`, else `~/.claude/templates/snippets/`) by section, only for: § *Migrations*
(an incoming PR has one), § *The release branch* (the target is one), § *The tester list*, § *When something refuses*.

## Phase 1 — What comes in

1. `git fetch --prune origin`. A target outside `git.prTo`: say so and go on.
2. **Which PRs:**
   - numbers → those, no question;
   - words → find them, show number, title and branch, confirm once. «اللي فتحتها» / "the PRs you opened": those this session opened, else those whose branch a
     `/task` line in `ai/_history.md` names. Cards: the PRs of their branches. «كله» / "all": every open PR into the target that is not a draft;
   - nothing said → on the release branch (a later entry of `prTo`), the earlier branch as ONE merge; elsewhere list the open PRs and ask once.
3. For each: `gh pr view <n> --json number,title,headRefName,baseRefName,isDraft,mergeable,statusCheckRollup,body,files`. A draft, another base or a failing
   required check stays out, named in the report.
4. Say it back in a few lines: target and SHA, in, out and why, which carry migrations.

## Phase 2 — Order, and the combined tree

1. **The target holds `branchFrom` first** when they differ (`staging`, with cards cut from `main`). `git rev-list --count origin/<target>..origin/<branchFrom>`
   above 0: cut `merge/<branchFrom>-into-<target>` from the target, `git merge origin/<branchFrom>`, resolve as below; it goes in first.
   Typing the command covers it. A target that takes only squash merges can never hold those commits: say so once, skip this and Phase 5's count.
2. **PRs with migrations go in migration order**, the others after them as given.
3. **Never rename or edit a migration the target already holds.** An incoming one that would sort before it is renamed on its own PR's branch.
4. **Build the combined tree**: `git worktree add --detach <dir> origin/<target>`, then merge each PR's head in that order. Never pushed. Tests and review read it.

**Never cherry-pick.** The copy leaves the real commits outside the target, and the gap grows with every card.

### Conflicts

Resolved on a branch of their own, never on the PR's branch, whose other PRs would then carry the target's history.

1. Cut `merge/<branch>-into-<target>` (or `git.conflictBranch`) from the target, or from step 1's branch while that is not merged. `git merge origin/<branch>` into it.
2. **File by file, both sides of each hunk read**, with what each change was for. Never one rule for all files (ours, theirs, one search and replace): that
   once dropped a key from a language file.
3. Generated files (API schema, client types, lockfile) are generated again, never merged by hand.
4. A number both sides raised (a version, a baseline count, a numbered list) merges in silence to one of them. Count it again.
5. Run the tests of each resolved file, the language-file key check, the migration order, and `testing.json` `stage1` (else lint, types, build). A guard that fails only because
   of how the commits arrived is reported with its fix, never edited to pass.
6. Push it and open its PR: which PR it replaces, how each file was resolved.

## Phase 3 — Check the combination, before anything merges

1. **Tests**: `testing.json` `joined`, else `stage2`, with base `origin/<target>`, run to its end so every red is named at once; else the changed files' tests; else `Combined test: not configured`. Never `full`.
   **Red: nothing merges.**
2. **Changed and untested**: the testing pack's `coverage-gap` on the combined tree, `--diff` with `BASE_REF=origin/<target>`. Not a stop; the person decides.
3. **Scenarios**: when `/walk-scenarios` is installed, `--diff origin/<target>`, else say `not installed`. Its BREAKS join the findings.
4. **Overlap review, read-only.** For each file and function an incoming PR touches, find who else touched it: the other incoming PRs, and
   `git log --first-parent origin/<target> -- <file>` since the PR's merge base (a merge commit gives its PR). For each pair: say what each is for in one sentence, read the shared path whole
   on the combined tree, and check both still hold. Look hardest at:
   - a rule, check or field one PR adds that the other's door does not pass; a caller of something the other changed;
   - stock, balances, permissions, status changes fed by callbacks or polls, retries;
   - events that come late or out of order: a status for a record since cancelled, replaced or sent again;
   - a rule that lives on one branch only.

   One reader does all pairs; above about eight, split them among at most 4, each given both diffs and both purposes, not your guess.

   A **finding** has a scenario: this state or input, this wrong result, who it hits, how many. Anything less is **a point to check**, reported, never fixed.
5. **The tester list** (§ in the sheet) goes to `ops-local/merge-to/<YYYY-MM-DD>-<target>-tests.md`.

### Where a fix goes

A fix must reach every `prTo` target. One made on the integration branch never reaches the release, and the card ships without it.

- **One PR is wrong, even alone** → its own branch. A target it already merged into gets a new PR from the same branch.
- **Only the combination is wrong** → the branch that lands second in the release: it merges the other in, gets a test that fails without the fix, and its release PR says "merge after #<other>".
- **It was already on the target** → its own branch from `branchFrom`, a PR into every target.
- **A slip in a resolution** → the merge branch; already merged: a small branch from the target.

Fixes go through `/fix-bug`. Then rebuild the combined tree and run this phase again for that PR.

**Phase 3.5, `--dry-run`: stop here.** Print order, conflicts and how they would be resolved, tests, untested points, findings, the tester list. Renames and merge branches stay local: nothing is
pushed, opened or merged. Remove the worktrees.

## Phase 4 — Merge

For each PR in order, its merge-branch PR where it has one:

1. Check again that it merges cleanly: the target moved with the last one. Someone else merged meanwhile: rebuild, and Phase 3 again for what is left.
2. `gh pr merge <n> --merge` where the repo allows merge commits, which keep the record the next run reads. Else the way `CLAUDE.md` names, else the one allowed.
3. A PR its merge branch replaced: one comment, `merged via #<m>`, and close it.

Where `CLAUDE.md` keeps merging for a person, print the exact lines instead and go on to the report. Never push to the target directly.

## Phase 5 — Confirm and report

Fetch. `origin/<target>` holds every merged head, `origin/<target>..origin/<branchFrom>` is 0, the migration order holds. Remove the worktrees. Cards are `/task`'s: write nothing on the board.

```
/merge-to staging — 4 merged · 1 open fix · ready for your word
Order:     #41 (migration 20261120…), #44 (migration 20261122…), #38, #47
Conflicts: #47 → #52 (merge/fix-sender-into-staging) — en.json per key; openapi.json generated again
Combined:  stage 2 over the incoming diff — PASS (212 tests)
Untested:  3 points — <file:line> · <file:line> · <file:line>
Scenarios: 2 flows · 24 cases · 1 breaks — ai/scenarios/<flow>.md
Review:    1 finding — #44 × #38: <state> → <wrong result>; hits <who>; fix PR #53 (open)
           2 points to check — <one line each>
Test list: 6 cards — ops-local/merge-to/<date>-staging-tests.md
Not merged: #45 (draft)
Not validated: full test, deploy — yours to start
```

A finding no test caught: name the test that would have.
