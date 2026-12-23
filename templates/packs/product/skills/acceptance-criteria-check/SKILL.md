---
name: acceptance-criteria-check
description: "Use when asked to check acceptance criteria, a spec, a ticket or user stories before building, or whether each criterion has a test: vague or untestable wording, numbers with no unit or place measured, criteria no test names, tests that name a criterion no spec has, Gherkin steps nobody wrote."
kind: skill
pack: product
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: acceptance-criteria-check

Ask one question of every criterion: **what would someone see if it failed?** No answer: it cannot be checked. An answer but no test names it: the first user finds out.

**Every criterion gets a row**, also those hidden in prose ("it should also…"). A link between a criterion and a test exists only when the test carries the criterion's id; never guess one from the name.

## Run it

`bash scripts/acceptance-criteria-check.sh <root>` from this skill's folder. It finds the ids the specs define and the tests cite, crosses them both ways with their lines, dry-runs Gherkin with an installed runner and runs `ears-lint.py` on `ai/runs/*/requirements.md`. Own prefixes: `PFX='AC|REQ|PAY'`. Two results are not a pass: `0 criteria` from `ears-lint` means the file has another format, and a dry run exits 0 with undefined steps: read its output.

Without Bash: read the specs in `ai/specs`, `ai/runs`, `specs`, `docs/requirements`, `.kiro/specs` or `.specify`; list every id; search each in the tests. No ids at all: `N/A (no criterion ids)` for §1 and §2.

## Classes

### 1. No test names it
An id counts in a test's title, tag, annotation or name; in a comment it does not. Then open the test: is it run (no `.skip`, inside the runner's folders), and does it **assert the outcome the criterion states**, or only walk the path? Medium; high for the main outcome or who may do what.

### 2. A test names an id no spec has
Renamed, merged or removed: read the spec's history. An issue-tracker number is fine. Low.

### 3. Gherkin that cannot run
A step with no definition, or with two; a definition no step uses. Steps under a skipped tag are not unused. Without the runner: read features and steps by hand, and say `NOT-RUN (<runner> not installed)`. Medium; low for unused.

### 4. It cannot be checked
Four tests on each:

| Test | Fails when |
|---|---|
| falsifiable | nothing could prove it wrong |
| observable | one must ask its author |
| bounded | an adjective stands where a number belongs |
| single | "and" joins two claims that can fail apart |

Name the class: `unbounded adjective` (fast, easy, robust), `deferred standard` (properly, as expected), `capability not behaviour` (should be able to), `blanket error clause` (handles errors gracefully), `compound`, `intent-dependent` (the user understands), `circular` (works as expected).

- **A number is not yet a limit**: it needs a unit, a percentile when it varies, where it is measured, and under what load or size.
- It changes something that exists: what does that do today, at `path:line`? "Faster than before" means something only with "before" measured.
- Safe: an adjective with its number beside it; a plain behaviour ("shows the ten newest"); a named standard one can open.
Medium; blocker on the main outcome.

## Prove it

Shapes: [`product-launch.md`](../../../../snippets/proof-oracles/product-launch.md) V427 (id join), V428 (steps), V429 (wording). Settled cases: [`precedents/product.md`](../../../../snippets/precedents/product.md) § 31 to § 35. Refute each row first ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 10); alone, tag it `self-verified`.

**Stop and say so when** there are no criteria at all (that is the finding: never invent them), nobody says who acts, or neither spec nor code shows what is being changed. A standard you cannot open: `DEFERRED`, never a pass. Criteria written after the code restate it: say so. Never rewrite a criterion in place: proposals go in their own part.

Neighbours: ambiguity, missing cases and the verdict on a spec, `@requirements-reviewer` (delivery pack); where a requirement comes from, `evidence-trace`; inside a delivery run, `trace-matrix.py <run_id>` and `@verifier`; whether the tests are strong or even run, testing `suite-execution-scan`.

Thousands of criteria: run the script on all, read by hand the release's own, then main outcomes, permissions and money; the rest is `Live, unreviewed (n)`.

## Output

```
| # | Criterion (verbatim) | Falsifiable | Observable | Bounded | Singular | Refuting observation | Test | Class |
<path:line>  medium  §4 unbounded adjective  <id>: <what is missing>. Proposal: <criterion>. Proof: V429
Totals: <n> criteria · pass <n> · fail <n>
§1 checked (21 → 1) · §2 none · §3 N/A (no .feature files) · §4 1 found
Verdict: VERIFIABLE | PARTIALLY VERIFIABLE (<n> failing) | NOT VERIFIABLE
```

`/audit-requirements --spec` takes the table word for word. All four classes get a state.
