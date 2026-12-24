---
description: "Reviews a PENDING DIFF and ends in a merge verdict (APPROVE / REQUEST_CHANGES / BLOCK) backed by a real test run. One code-reviewer by default, one more for money, permission or schema, detectors by signal; `--full` sends the whole panel. Read-only: it never edits. Not for ranking what is wrong with existing code (`/audit`), making code better (`/optimize`), staged files at commit time (`/pre-commit`) or a repo pulse with no diff (`/check-health`)."
allowed-tools: [Read, Grep, Glob, Bash, Skill, Task]
---
<!-- generated-from: templates/packs/code-quality/commands/review-changes.md
     Literal-copy fallback for /setup-project Phase 4.2-AUTHOR when extraction has no signal. Check 8b compares the two
     bodies line for line (COPY-DRIFT). Do not hand-edit: edit the source and run validate-pack-consistency.sh --recopy-apply. -->

# /review-changes [<base>] [--full]

May this change merge? Read the diff, run its tests, send one reader, try to break what comes back, give the
verdict. Never edit. Every finding names a `<file>:<line>` and a fix, or it is dropped.

**This page is all an ordinary diff needs.** The rest is in [`review-changes-full.md`](../../../snippets/review-changes-full.md);
open only the section named here, only for the case that needs it:

| The case | Read there |
|---|---|
| `--full`, or a person asked for the whole panel | § *The panel* |
| the diff holds a workflow, an image, Kubernetes, Terraform or an AI prompt | § *Files that are not product code* |
| the brief gives `card=`, `record=` or `run_id` | § *Under a run record*; who reads is [`card-run-record.md`](../../../snippets/card-run-record.md) § 5 |

## 1. The diff

```bash
git status --short
git diff <base>...HEAD --stat; git diff HEAD --stat     # commits, then staged and unstaged
git diff <base>...HEAD; git diff HEAD
```

`<base>` is the PR's target, else the default branch. Read untracked files too. Nothing changed: stop.
Then read what it serves: the card's file, else `requirements.md`, else the card and its spec. None: write `spec: not read — <why>`.

Size it by what it reaches, never by its line count, with the words of `/task`: **line** (a text, a colour, a clear
condition), **small** (one known place), **medium** (one feature in several places), **large** (a system, or a rule that meets
many others). Then `Sensitive`: does it change a figure of money, who may do or see what, or the
database's shape? Say both in one line and go on.

## 2. Run the tests

Test files in the diff prove nothing. Run the project's own command (`.claude/testing.json` `stage2`, else `ai/stack.md`,
`CLAUDE.md` or the manifest) on the suites that cover the diff, and its type check. No way to select them: run the test
files of the changed folders. The whole suite needs the person's word.

| What happened | Write | Verdict |
|---|---|---|
| exit 0 | `Suite: GREEN (<n>/<n>, <command>)` | `APPROVE` is possible |
| exit not 0 | `Suite: RED (<failing tests>)` | `BLOCK`: report it and stop |
| it cannot run here | `Suite: UNVERIFIED — <why>` | at best `APPROVE (SUITE UNVERIFIED)` |

## 3. Check on every diff, whatever its size

- **Secrets**, in every changed file, tests and config included: `secret-scan-method`; not installed, search the added lines for
  key prefixes (`AKIA`, `sk-`, `ghp_`, `-----BEGIN`), passwords, connection strings, and an `.env` or key file. A real one is
  `BLOCK`; print its place, never its value.
- **A new package** (not a version bump): `deps-audit`, else the same questions: does the project already have one, is it maintained,
  licence, known holes, weight. On a security or data path with no reason given it is a blocker.
- **New behaviour with no test**, even when no test file changed: `coverage-gap`, else search the tests for each added function, branch
  and write. A request; a blocker on a write, a permission or saved data.
- **What the spec asks and the diff lacks.** A line not built, or built with no test, is a blocker. "Left out" or "out of
  scope" in the PR text is a question to the person.

A medium, large or sensitive change with a PR or commit body also needs its change brief: `change-brief` mode B. Missing or failing is a blocker.

## 4. Detectors, by signal

On a line or small change `code-reviewer` asks these itself: run none. On the rest, run a detector only when a changed line gives
its signal. Its rows are candidates.

### Code-quality detectors (this pack), by signal on the changed lines

| A changed line has | Run |
|---|---|
| a `catch`, a promise, an outbound call, a queue or webhook handler, a lock or busy flag | `error-handling-scan` |
| a parse, a storage read, a cast or non-null, a checker setting | `type-safety-scan` |
| arithmetic on money, quantity or dates, a status switch, a comparator, a cut-off | `correctness-smell-scan` |
| a suppression, an analyzer setting, an ignore list, the CI lint step | `suppression-scan` |
| a bug fix, pasted code | `duplication-scan` |
| a removed caller, export or branch | `dead-code-scan` |

### Other packs

| A changed line has | Run |
|---|---|
| a query, a list, a call inside a loop | `n-plus-one-scan`, `query-shape-scan` |
| a migration | `/migration-review` (database pack, when installed) |
| a route, a request or response shape | `api-snapshot` |
| a test, a double, a runner setting | `assertion-strength-scan`, `test-double-scan`, `flake-source-scan`, `suite-execution-scan` |
| a component or a hook | `a11y-code-scan`, `render-correctness-scan`; `a11y-scan` too when the app runs |
| file work, heavy work or waits inside a request | `request-path-scan` |
| something a document describes | `doc-drift-scan` |

Fired, installed and did not run: `UNREVIEWED(<detector>)`. Not installed: its question stays with `code-reviewer`; name it.

## 5. Send the readers

| Change | Readers, in one message |
|---|---|
| line, small | `code-reviewer` |
| medium, large | `code-reviewer`; `ui-reviewer` when a screen changes |
| `Sensitive`, any size | one more for each kind: money `domain-model-auditor`; permission `security-auditor`, or `tenant-isolation-reviewer` when it is about which tenant's data is reached; schema `schema-reviewer` |
| `--full` | everyone § *The panel* names |

Only formatting or a lockfile: no reader. The brief holds the changed files, the diff, the spec, the size,
the § 2 results and the § 4 rows, never the builder's story. A `code-reviewer` report whose `Walked` line leaves a
file out goes back to it once, for those files. For each domain in `.claude/_domain-coverage-report.md` whose code the diff touches and whose reader is
`code-reviewer`, add `lens: .claude/lenses/<domain>-review.md` (payment, ledger, subscriptions, workflow, settings, forms).

**Missing-agent rule.** A reader that is not installed, or that did not return, is `UNREVIEWED(<axis>)`: name the pack that brings it and
end `INCOMPLETE`. Never grade it yourself, never leave it out.

### Category-based

The table of file kind to reader is in [`review-changes-full.md`](../../../snippets/review-changes-full.md) § *The panel*; `/pre-commit` reads its rows there.

## 6. Refute, then decide

1. Findings are candidates. You did not find them, so try to break each blocker and request yourself: open the line, its callers and its guards
   ([`refute-before-report.md`](../../../snippets/refute-before-report.md) § 10; security: [`finding-verification.md`](../../../snippets/finding-verification.md)).
   On a large or sensitive change, or `--full`, send them to `@verifier` in mode `refute`, with the paths and never the reader's reasons.
2. Stands: post it. One fact unsettled: a question with its check, never a blocker. On lines the diff did not touch:
   Pre-existing, never blocks. Broken, or no input that makes it fail: count it only.
3. One fault, one line, understood alone (never "same"), with its own `<path>:<line>` and fix: four faults in one dialog are four findings, or
   only one gets fixed. One cause in many places is one finding. Five nits at most, no style a formatter owns, no praise ([`posting-bar.md`](../../../snippets/posting-bar.md)). Second
   round: important findings only.

| What is left | Verdict |
|---|---|
| suite red, a real secret, or a proven fault in security, tenant isolation or saved data | `BLOCK` |
| any other proven blocker | `REQUEST_CHANGES` |
| only requests and nits, suite green | `APPROVE` |
| the same, suite unverified | `APPROVE (SUITE UNVERIFIED)`, with why |

An `UNREVIEWED` reader is never a clean pass: write `INCOMPLETE` beside the verdict.

## Output

```
## /review-changes — <branch>

**Verdict: <verdict>** — <one line: why>
Change: <what behaves differently> · <size> · Sensitive: <none | kind — what>
Suite: <GREEN | RED | UNVERIFIED line of § 2>
Spec: <n> of <n> lines built | not read — <why>
Readers: <who ran> · Detectors: <what ran> · <UNREVIEWED(<axis>) …>

### Blockers (N)
1. [tenant] <path>:84 — the raw query has no tenant filter: one tenant's report shows another's orders.
   Fix: add `AND tenant_id = :tenantId`.
   Verify: a test with two tenants.

### Requests (N)
### Nits (N)
### Questions (N)
### Pre-existing (N)

Verification: <n> candidates → <F> findings · <U> unconfirmed · <P> pre-existing · <R> refuted

## What to do next
MUST FIX: 1. <path>:<line> — <issue>. Fix: … Verify: …
SHOULD FIX: 2. …
OPTIONAL: 3. …
Then: re-run `/review-changes`, run `/learn-from-task`, open the PR.
```

`What to do next` is always last, numbered in one sequence, and holds only findings above
([`review-action-plan.md`](../../../snippets/review-action-plan.md)). On `APPROVE` it is one line: clear to open the PR.
