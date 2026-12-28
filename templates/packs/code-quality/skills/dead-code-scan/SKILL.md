---
name: dead-code-scan
description: "Finds dead code: files and exports nothing loads, statements after a return, checks that never run, feature flags with one value everywhere, commented-out code. Looks at globs, config and string names first. Not for unused packages (@dependency-auditor)."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: dead-code-scan

Dead code gets found, upgraded and fixed as if it ran. Deleting live code is worse, so "nothing imports it" opens the question and never answers it.

About 60 files or fewer: list every file, search each one's name, then each export. Larger: `bash <this skill's base directory>/scripts/dead-code-scan.sh <root>`. Group **N** feeds **§N**; group 0 lists the loaders that reach files by pattern or name; `TEST-ONLY` is used by tests alone; `ONE VALUE` is a switch every committed file sets the same (`scripts/dead-names.py`). `NOT-RUN` and `FAILED` were not searched: the class is `partial` or `blocked`, never clean.

The stack's own tools and their traps, installed ones only (absent `NOT-RUN`, errors `blocked`): `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md` (NestJS: ts; Django: python). A tool that could not load a config calls everything unused: that run is `blocked`.

## Before you say "unused"

Do all five, and write down what each gave:

1. **By name:** relative, alias, re-export, dynamic `import()`, and the bare name as a string anywhere (config, Dockerfile, CI, cron, another language).
2. **By pattern:** a glob, `require.context`, autoload or entity pattern over its folder. One such line clears every file it matches.
3. **By the framework:** route folders, commands, migrations, admin files; decorators found by scanning; a container token, a task or a callback given as a string.
4. **By outsiders:** `main`, `bin`, `exports`, `__all__`. No caller here does not mean no caller: ask.
5. **By tests only:** production never runs it. Still a finding; its test goes with it.

All empty: a finding, on the file's first line, and each unused export of a live file on its own.

## Classes (the number is the §)

1. **Unused files and exports.** LOW; MEDIUM when it looks like the live version of a rule (money, tax, permission), since the next fix may land in it. On a diff: what the change orphaned.
2. **Unused dependencies:** hand the tool's list to `@dependency-auditor`.
3. **Code that never runs:** after `return`, `throw` or exit; a constant condition; a branch an earlier one took; a check below an early exit. Ask what the author meant it to do. A log line is LOW. **A limit, permission, validation or money check is HIGH:** the refusal the code seems to make never happens. That is a behaviour bug, proved by the test of the intended refusal, even when it is only commented out.
4. **A flag with one value.** List its value in **every** environment's file, the default in code, and every caller or platform that can change it. One value everywhere: the other branch is dead, and it is no safe way back, because nobody ran those old rules lately. Report the line that reads the flag, with the values and the dead branch. Not launched yet, an experiment, or set outside the repository: **Unconfirmed**, naming who can say. LOW; MEDIUM when the dead branch holds other money or access rules.
5. **Commented-out code and settings nothing reads:** three or more lines; an env key no source, image or deploy file reads; a fixture no test loads. Hardening.

Safe: a loader or outsider from the list above (cite its line), a constant that differs between builds, the "all cases handled" line of a switch, generated code. Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 28, § 40, § 54, § 56, § 57, § 64, § 65, § 90.

## Prove it

On a scratch branch remove it, build, start the app or import every entry (`smoke-verify`), run the tests ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, *Boot*, V86). No shell: the five searches prove §1, the values table §4, the line itself §3.

This skill deletes nothing. Removal goes to `/simplify` or `/optimize`, a check that should have run to `/quality-fix`. Ask before removing a public name, a reader of stored data or a migration.

A folder of 100 hits is usually one missed loader: settle that first. What you did not reach is `Live, unreviewed (k groups / n hits)`. Old but reachable code: `debt-ledger`. Copies: `duplication-scan`.

## Output

```
src/orders/limits.ts:48  HIGH  §3 the credit-limit check sits after return
  an order over the limit is accepted (test fails) · fix (/quality-fix): move the check above the return
src/tax/old-rates.ts:1  LOW  §1 unused file  0 importers, 0 string uses, no loader covers src/tax · fix: delete
Verification: 140 candidates, 2 findings, 1 unconfirmed, 137 refuted (106 by one glob line)
Class coverage: §1 checked · §2 handed over (3) · §3 checked · §4 checked (2 flags) · §5 checked
```

All five classes on every run. A HIGH row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it last and mark it `self-verified`.
