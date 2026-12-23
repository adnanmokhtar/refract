---
name: dead-code-scan
description: "Use when asked for dead, unused or unreachable code, or stale feature flags: files and exports nothing loads, statements after a return, checks that never run, flags with one value everywhere, commented-out code. Checks globs, config and string names before saying unused."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: dead-code-scan

Dead code misleads: it turns up in searches, gets upgraded and fixed as if it ran, and a reader cannot tell it from the live path beside it. Deleting live code is worse. So "nothing imports it" opens the question; how else it could be loaded answers it.

## Run it

`bash <this folder>/scripts/dead-code-scan.sh <root>` prints groups of `file:line`; group **N** feeds class **§N**, group 0 lists the loaders that reach files by pattern or name. `TEST-ONLY`: only tests use it. `ONE VALUE`: every committed file gives a switch the same value (`scripts/dead-names.py`, with the names only one line holds). `NOT-RUN` and `FAILED` mean nobody looked: `partial` or `blocked`, never clean.

About 60 files or fewer: list every file, and for each one search its name, then each export. No shell: search `import`, `require(`, `glob`, `import.meta.glob`, `require.context`, `autoload`, `return` and `throw` followed by code, `if (false`, `process.env`, `getenv`, `FEATURE`, `ENABLE`, `isEnabled`.

The project's own reachability tools and their traps: open only the file of a stack you found (NestJS: ts; Django: python). `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md`. A tool that could not load a config calls everything unused: that run is `blocked`.

## Before you say "unused"

Do all of these, and write down what each gave:

1. **By name, every way:** relative, alias, re-export, dynamic `import()`, and the bare name as a string anywhere (config, Dockerfile, CI, scripts, cron, other languages).
2. **By pattern:** does a glob, `require.context`, autoload or entity pattern cover its folder? One such line clears every file it matches.
3. **By the framework:** route folders, modules, commands, migrations, admin and app files; decorators and annotations found by scanning; a container token, a task or a callback given as a string.
4. **By outsiders:** `main`, `bin`, `exports`, `__all__`, a public library name. No caller here does not mean no caller: ask.
5. **Only tests use it:** production never runs it. Still a finding; its test goes with it.

All empty: it is a finding, on the file's first line, and each unused export of a live file on its own. Old age proves nothing.

## The classes

### 1. Unused files and exports
As above. LOW; MEDIUM when it looks like the live version of a rule (money, tax, permission), since the next fix may land in it. On a diff: what the change orphaned or added unused.

### 2. Unused dependencies
Hand the tool's list to `@dependency-auditor`.

### 3. Code that never runs
A statement after `return`, `throw` or exit; a condition that is always or never true; a branch an earlier branch already took; a check below an early exit. Ask what the author meant it to do. A log line: LOW. **A limit, permission, validation or money check: HIGH**, because the refusal the code seems to make never happens. That one is a behaviour bug: write the test of the intended refusal.

```
BAD:   return approve(request);
       if (request.amount > cap) throw new OverCap(cap);   // never reached
```

### 4. A flag with one value
For each flag or on/off setting the code reads, list its value in **every** environment's file, the default in code, and every caller or platform that can change it. One value everywhere: the other branch is dead, and it is not a safe way back, because nobody has run those old rules lately. Report it at the line that reads the flag, naming the values and the dead branch. Not yet launched, an experiment, or a value set outside the repository: **Unconfirmed**, naming who can say. LOW; MEDIUM when the dead branch holds different money or access rules.

### 5. Commented-out code and settings nothing reads
Three or more lines of disabled code; an env key no source, image or deploy file reads; a fixture no test loads. A quoted example in a comment is prose. Hardening, but a commented-out security or money check is §3.

## What makes it safe

- A loader, framework, token or outside consumer from the list above: cite the line.
- A constant that differs between builds (`NODE_ENV`, debug); the "all cases handled" line of a switch.
- Generated code. Shapes a framework demands.

Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 28, § 40, § 54, § 56, § 57, § 64, § 65, § 90.

## Prove it

On a scratch branch remove it, build, start the app or import every entry (`smoke-verify`), run the tests. All green, and the tool no longer lists it: dead ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, *Boot*, V86). No shell: the five searches, each with its result, are the proof for §1; the values table for §4; the line itself for §3. Restore, and show `git diff --exit-code` is clean.

This skill deletes nothing. Plain removal goes to `/simplify` or `/optimize`; a check that should have run goes to `/quality-fix`, test first. Ask before removing a public name, a reader of stored data or a migration. Never comment it out or add an ignore entry instead.

Many hits: a folder of 100 is usually one missed loader. Settle that first, then files before exports; the rest is `Live, unreviewed (k groups / n hits)` with the command that continues.

## Not this skill

Old but reachable code: `debt-ledger`. Copies: `duplication-scan`. A whole replaced subsystem: `@legacy-modernizer`. Stale suppressions: `suppression-scan`.

## Output

```
src/orders/limits.ts:48  HIGH  §3 the credit-limit check sits after return
  an order over the limit is accepted (test fails) · fix (/quality-fix): move the check above the return
src/tax/old-rates.ts:1  LOW  §1 unused file  0 importers, 0 string uses, no loader covers src/tax · fix: delete
Verification: 140 candidates, 2 findings, 1 unconfirmed, 137 refuted (106 by one glob line)
Class coverage: §1 checked · §2 handed over (3) · §3 checked · §4 checked (2 flags) · §5 checked
```

A hit is not a finding. A HIGH row stands only after a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); run alone, do that pass yourself and mark it `self-verified`. All five classes on every run; never "no dead code" without that line, or from a tool that never ran.
