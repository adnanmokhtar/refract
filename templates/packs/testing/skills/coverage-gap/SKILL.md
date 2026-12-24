---
name: coverage-gap
description: "Use when asked what is not tested, before a release or after a change. Finds code no test runs or pins. Errors and refusals no test asserts, guarded routes with no refusal test, money or auth modules with no test, changed lines no test executes, outside APIs with no contract test. --diff or --whole-repo."
kind: skill
pack: testing
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: coverage-gap

The fault: code that would break unseen because no test reaches it. A coverage percent does not answer this; a named line, route or error
with no test does. A line that runs but is not checked is `mutation-probe`'s and `assertion-strength-scan`'s.

## Run

1. **Make the lists first.** From the shipped files write every `throw`, refusal, `catch` and early return; every guarded route; every money, auth, tenant,
   webhook and retry-safety module; every outbound client. Beside each, name the test that asserts it. A blank is the candidate. A small repo
   (about 60 files or fewer) needs no more than this.
2. Larger, or a diff: run `bash <this skill's base directory>/scripts/coverage-gap.sh <root>` (installed as `.claude/skills/coverage-gap/scripts/`) with
   `MODE=whole-repo`, or `MODE=diff` (the default) and `REPORT=<merged coverage report>`. Group **N** feeds class **§ N**; group 0 is context; `NOT-RUN`
   was not searched. An empty `base` in the first line means § 1 did not run: set `BASE_REF`. No Bash: step 1, marked `checked (manual)`.
3. For a coverage report open the stack file: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md),
   [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md), [`rust`](references/rust.md). It has the
   command that counts every source file, and each tool's trap. Merge unit, integration and e2e before you call a line unexecuted.

On a diff, code the change did not touch is **Pre-existing**: listed, never blocking.

**A finding** can be reached by a route, job or caller, is named or run by no test at any level, and no stated reason excludes it. A name that
appears only in a mock, or only in a passing-case test, does not count as tested.

## Classes

### 1. Changed line, branch or file no test executes
High on error, auth and money paths and for a missing file; medium on logic; low on glue. `UNEXECUTED`: 0 hits. `ONE-SIDED`: one branch never taken.
`NOT-INSTRUMENTED`: **the file is not in the report at all, and `diff-cover` counts it as fine.** Without a report this class is
`blocked (no coverage report)`. Never use a report from a narrowed run (`--changedSince`, one shard). Types, imports, braces and generated code are not lines.

### 2. Guarded route with no refusal test
High; critical on money or tenant data. Three refusals: no token, wrong role, another tenant. A 200 test of the same route is not one, and a test of the
decorator pins the label, not the guard. Safe: a sweep that asserts the refusal over every registered route (read what it leaves out). A helper may
build the path or assert the refusal: read it.

### 3. Error or refusal no test asserts
High on payment, auth and data writes, else medium. For each error class and each `throw` line: does a test drive the code there and assert its type, code
or HTTP status? One error thrown at two places needs both. Also a `catch` that turns a failure into an answer, and the failure of an outside call.
Safe: an impossible state (`assertNever`); a boundary test that asserts the mapped status for this path.

### 4. Critical module with no test
High. Named or used for money, auth, tenant, webhooks or retry safety, and no test imports it or reaches it through a route. Safe: type-only, a port, generated;
reached by an e2e test that asserts its effect.

### 5. Route tested only through mocks
Medium; high on write paths. Every test of the route mocks the layer below, so nothing proves the wiring. Fix: one test through the real app and database.

### 6. Outside API with no contract test
Medium; high when another team or a vendor owns it. The client reads a reply no test compares with the provider. Safe: the reply is checked
against a schema (one step lower); a generated client built in the same CI. Fix: `contract-test`.

### 7. Fix with no regression test
Medium; high on §§ 2 to 4 surfaces. A fix commit that changed logic, and nothing fails on the old code. Safe: the test came in the next commit; config or copy only.

## Proof

- § 1: 0 hits, or absence, in a report from a run that included the file.
- §§ 2, 3: remove the guard, the tenant condition or the error's handling in a scratch copy and run the suite. Green proves the gap. One run settles every route
  behind that guard.
- § 4: the merged report. § 5: break the module wiring; unit tests stay green. § 6: change a field the client reads; still green. § 7: the suite on the
  fix's parent.
- By reading alone: every test file searched for the name, its code, its status and its route. In a small repo read whole, that settles it;
  in a large one the row is Unconfirmed with the run that settles it.

Commands: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Testing. Safe shapes: [`precedents/testing.md`](../../../../snippets/precedents/testing.md) § 31, 40, 45. A "covered by e2e"
comment is a claim to check.

## Not here

Coverage settings that hide code → `suite-execution-scan` § 5. A floor lowered by this diff → `test-integrity.py`. The hole behind a guard →
`@auth-reviewer`, `@tenant-isolation-reviewer` (security pack; not installed: report it here, tagged `security-class`).

## Output

```
coverage-gap --diff: base 8f3c2a1, report coverage/lcov.info (every source file counted)
1. src/billing/limits.ts:41                                           [report-with-fix]  high
   § 3 OverLimitError is thrown and no test asserts it (0 hits). Fix: send LIMIT + 1, expect the error; LIMIT passes.
Verification: 7 candidates, 1 finding, 1 unconfirmed, 5 cleared
Class coverage: § 1 checked (61 lines → 0) · § 2 checked (3 → 0) · § 3 checked (2 → 1) · … · § 7 checked
```

A finding opens on the `throw`, the route or the module's first line, never on the test folder. `[report-with-fix]`: the absence is proven and the test to add is named.
`[report-flagged]`: one link unproven, named with its command. All seven classes are printed: `checked`, `checked (manual)`, `N/A (<reason>)`, `blocked (<reason>)` or
`Live, unreviewed (n)`. A high row is confirmed by a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass yourself and
tag it `self-verified`.
