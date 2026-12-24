---
name: knowledge-ref-scan
description: "Use to check that what AI files name exists: paths, symbols, commands, skills, ADR ids, anchor markers."
kind: skill
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: knowledge-ref-scan

Finds names in the AI knowledge files that lead nowhere. The agent opens the missing file, imports the renamed class, or runs the removed script, and nobody stands in between. A finding needs four things: the line is about this project today; the name does not resolve; it once did, or the project must have it; and the fix has a name. A name that was never in the history is `unconfirmed`.

## Run it

`scripts/knowledge-ref-scan.sh <root>` runs the engine `scripts/knowledge-refs.py` (it shares `scripts/kn_common.py` with the other four knowledge scans) and three plain searches that must not find more than the engine did. Read the head of the output first: how the files were listed (`git` or `find`), how many were read, which command sets were known. Exit 0 is clean, 1 is rows, 2 is blocked. After a fix, `python3 -I scripts/knowledge-refs.py <root> --only=<file>:<line>` is quiet. `--expand` lists every place, `--all` adds the rows it set aside, `--classes=1,3` narrows, `--global-dir=<dir>` and `--no-global` choose the global commands.

**Without Bash:** list the folders and manifests first. Then read each knowledge file and look up every path in backticks, links and code blocks, every command, every `@agent` and `/command`. A folder listing shows letter case; opening the file on a Mac does not.

How a path resolves: exactly, from the file's own folder, from any package root, with no extension, through a `tsconfig` alias or a workspace package name, as the unique end of one tracked path, or as an ignored build output.

## Classes

### 1. Dead path (KN-01)
A link, backtick, code block or `@import` that reaches nothing. Renamed: name the successor, after opening it to see that it still does the same job. Deleted: name the commit. A path that differs only in letter case works on a Mac and fails on Linux. Never existed: a typo, a plan, or another codebase. Medium; high in a file that loads every session or in an anchor block.

### 2. Dead symbol (KN-02)
A class, function or constant this project once had and has no more. Left only in a comment: still dead. Never in the history: an outside library's name, drop it. For `Class.method`, check the class. Medium; high in an anchor block.

### 3. Dead command, script, skill or agent (KN-03)
A package script (look in the package that `--filter` or `cd` names), a `make` or `just` target, a slash command, a skill, an agent. Three cases: it exists nowhere; it was renamed; it is in the framework's catalogue but not installed here. Fine: a global command, a plugin's, a Claude Code built-in, a URL route, `bun run <file>`, a word in a shell comment, an npm scope after `@`. High in a file that loads, else medium.

### 4. Dead page or ADR number (KN-04)
`ai/patterns/x.md`, a runbook, `ADR-NNNN` with no file. Find the ADR folder first: what the index declares, else the folder with most numbered files. A superseded ADR has a file, so it is not this class. Medium.

### 5. Path only the framework has (KN-05)
An installed agent, command or skill that sends the reader to a file of the framework's own repository: its generator script, a scan file that setup deletes, a pack folder. If the project really has that file it resolves. One header line copied into many files is one finding; its fix is in the generator. Medium.

### 6. Broken managed markers (KN-15)
`<!-- project-specific:start -->` and `:end` must be one pair per file, at the start of a line, outside code fences. Nested, unclosed, end with no start, or two live blocks: the next refresh eats or doubles text. Medium.

## Prove it

Quote the line and show what is missing: the folder listing, the manifest's scripts, the commit. Oracles V490 to V493 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); what is not a finding, with the reason, in [`precedents/learning.md`](../../../../snippets/precedents/learning.md) (most used: generated targets, history, templates, outside symbols, short paths, plans, another codebase, generic pack text, HTML comments, global commands).

Hundreds of rows: take one cause at a time. Files that load every session first, then renamed, then deleted, then the never-existed groups. What you did not open is `not reviewed (<n>)`, never clean.

Not here: a name that resolves but states a wrong fact (`knowledge-fact-scan`); a citation inside a memory entry (`memory-hygiene-scan`); human docs (`doc-drift-scan`).

A second reader confirms high rows, or mark them `self-verified`. Never edit a generated block by hand to close a row. Write nothing in the repo.

## Output

```
<file>:<line>  high  KN-03  <the name as written, and how it fails to resolve>. Also: <n places>. Fix: <repoint to X | delete the line | install X | fix the generator>
Classes: <each of the 6: found n | looked, none | N/A why | NOT-RUN why>
```
