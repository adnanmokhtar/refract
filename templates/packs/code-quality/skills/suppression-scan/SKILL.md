---
name: suppression-scan
description: "Finds what the linters or type checker were told to ignore while CI stays green: blanket or file-wide suppressions, a silenced rule over a live bug, rules off, at warn or scoped away. Proved by running the rule. Not for skipped tests (suite-execution-scan)."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: suppression-scan

A suppression claims that one diagnostic is wrong at one line. Three kinds are not that: one that names no rule or covers a file, and so hides every error added later; one that hides a bug the tool had found; a config that keeps a rule from failing CI.

About 60 files or fewer: every file's top, every directive, then the lint, type and CI config. Larger: `bash <this skill's base directory>/scripts/suppression-scan.sh <root>`. Group **N** feeds **§N**; group 0 is the analyzers, what CI runs, and the count of directives. `NOT-RUN` and `FAILED` were not searched: the class is `partial` or `blocked`, never clean.

No search sees: a reason that only points elsewhere ("see above": follow it once and judge that line), and a rule that is silent with no comment at all: a `files` pattern that matches nothing from the folder CI runs in, an `ignores` over shipped code.

Directive forms, the re-run command and silencing settings per stack, installed tools only (absent `NOT-RUN`, errors `blocked`): `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md` (NestJS: ts; Django: python).

## Classes (the number is the §)

1. **Blanket, rule-less or file-wide**, in a production file. A finding by itself, not a style note. Then read the covered code as if the directive were not there. **The directive is one line of the report, each bug under it another.** LOW for one line; MEDIUM for a file or more; the hidden bug's severity when there is one.
2. **A named rule silenced over a live bug.** What does the rule say at the line when it runs (a project's own rule: read its message)? Does the reason name the fact that makes the line safe, and is that fact true now? Live, and the reason missing, empty or false: a finding, the hidden bug's severity, at least MEDIUM. The rule prints nothing there: stale, Hardening, delete it. In tests, silencing `console.error` can hide the failure the test exists for.
3. **A rule that cannot fail CI:** a bug-finding rule `off`; at `warn` with no `--max-warnings 0`; a `files` pattern anchored at a folder CI does not run from; `ignores` over shipped source; a preset that excludes unchecked errors; `continue-on-error`, or no lint step. MEDIUM; HIGH when the strict run shows a live bug on a money, write or access path. A tool never set up is no suppression: `partial (no lane)`.

**Safe:** a specific rule on one line with a reason the code shows to be true; generated or vendored files; `@ts-expect-error` in a test that asserts a type error; a dated exception list whose count only falls. Tests and stories are Advisory, unless they hide something in shipped code. More: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 2, § 7, § 18, § 29, § 54, § 60, § 74 to § 83.

## Prove it

Run the rule with suppressions ignored, in a scratch copy: `npx --no eslint --no-inline-config -f json <files>`, `ruff check --ignore-noqa <files>`, or the directive deleted and the checker run again. For §3, `npx --no eslint --print-config <file>` from CI's folder shows the severity that really applies ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V84). No tool to run: §1 stands on the line; §2 stands when the bug is plain in the code, else **Unconfirmed** with the command written out.

Never delete a directive in the scanned tree. Never fix with a wider ignore, a baseline entry or a lower level: fix the code, or name the rule and a reason that can be checked. After a fix, `scripts/fix-diff-check.sh <base>` lists assertions removed, suppressions added and tool config touched.

Many hits: group by rule, then by reason (one reason clears its group); bug-finding and project rules first, production before tests. The rest is `Live, unreviewed (k groups / n hits)`.

A silenced security rule goes to `sast-scan`; a checker off for a file or project (`@ts-nocheck`, `ignore_errors`) to `type-safety-scan` §3; the hidden bug to the detector of its class (credit both). Owner not installed: list it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
web/src/use-settle.ts:41  HIGH  §2 no-floating-promises silenced, no reason, over api.settle(id)
  re-run prints it at :42 · a rejected settle still shows "done" (test fails) · fix: await, show the error, delete the directive
Verification: 9 candidates, 1 finding, 1 unconfirmed, 6 hardening, 1 refuted
Class coverage: §1 checked (0) · §2 checked (90 directives, 6 rules, 1 finding) · §3 checked (4 ignores read)
```

All three classes, every run. A HIGH row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it last and mark it `self-verified`.
