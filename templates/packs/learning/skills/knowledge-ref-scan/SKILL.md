---
name: knowledge-ref-scan
description: "Checks that what AI files name still exists: paths, classes, commands, skills, ADR numbers, block markers. For dead links in CLAUDE.md, rules or ai/. Not for a wrong fact about a name that exists (knowledge-fact-scan) or human docs (doc-drift-scan)."
kind: skill
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: knowledge-ref-scan

An agent opens the missing file, imports the renamed class or runs the removed script, and nobody stands in between. A finding needs four things: the line is about this project today; the name does not resolve; it once did, or the project must have it; and the fix has a name. A name that was never in the history is `unconfirmed`.

## Run it

`scripts/knowledge-ref-scan.sh <root>` runs `scripts/knowledge-refs.py` (it shares `scripts/kn_common.py` with the other four knowledge scans) and three plain searches that must not find more than the engine did. The head of the output says how files were listed and how many were read. Exit 0 is clean, 1 is rows, 2 is blocked. `--only=<file>:<line>` is quiet after a fix, `--expand` lists every place, `--all` adds the rows it set aside, `--classes=1,3` narrows, `--global-dir=<dir>` and `--no-global` choose the global commands.

It reads an installed skill, agent or command only between its `project-specific` markers. `.claude/skills/*-facts/SKILL.md` has none: search each name on those pages yourself.

**Without Bash:** list the folders and manifests, then look up every path, command, `@agent` and `/command`. A folder listing shows letter case; opening the file on a Mac does not.

A path resolves exactly, from the file's own folder, from any package root, with no extension, through a `tsconfig` alias or a workspace package name, as the unique end of one tracked path, or as an ignored build output.

## Classes

1. **Dead path (KN-01).** Renamed: name the successor, after opening it to see that it still does the same job. Deleted: name the commit. Wrong letter case works on a Mac and fails on Linux. Medium; high in a file that loads every session or in an anchor block.
2. **Dead symbol (KN-02).** Left only in a comment: still dead. Never in the history: an outside library's name, drop it. For `Class.method`, check the class. Medium; high in an anchor block.
3. **Dead command, script, skill or agent (KN-03).** Look in the package that `--filter` or `cd` names. Three cases: nowhere; renamed; in the framework's catalogue but not installed here. Fine: a global command, a plugin's, a Claude Code built-in, a URL route, `bun run <file>`, a word in a shell comment, an npm scope after `@`. High in a file that loads, else medium.
4. **Dead page or ADR number (KN-04).** Find the ADR folder first (`decision-record-scan`). A superseded ADR has a file, so it is not this class. Medium.
5. **Path only the framework has (KN-05):** its generator script, a scan file that setup deletes, a pack folder. One header line copied into many files is one finding; its fix is in the generator. Medium.
6. **Broken managed markers (KN-15).** One pair per file, at the start of a line, outside code fences. Else the next refresh eats or doubles text. Medium.

## Prove it

Quote the line and show what is missing: the folder listing, the manifest's scripts, the commit. Oracles V490 to V493 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); what is not a finding in [`precedents/learning.md`](../../../../snippets/precedents/learning.md).

Hundreds of rows: one cause at a time, files that load every session first, then renamed, deleted, never-existed. What you did not open is `not reviewed (<n>)`, never clean. A citation inside a memory entry is `memory-hygiene-scan`'s.

A second reader confirms high rows, or mark them `self-verified`. Never edit a generated block by hand to close a row. Write nothing in the repo.

## Output

```
<file>:<line>  high  KN-03  <the name as written, and how it fails to resolve>. Also: <n places>. Fix: <repoint to X | delete the line | install X | fix the generator>
Classes: <each of the 6: found n | looked, none | N/A why | NOT-RUN why>
```
