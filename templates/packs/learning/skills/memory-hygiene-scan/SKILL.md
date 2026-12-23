---
name: memory-hygiene-scan
description: "Use to check recorded lessons, drift and failures: stale, duplicate, contradicting, stuck, or never read by the hook."
kind: skill
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: memory-hygiene-scan

Finds recorded lessons that mislead or that nobody will ever see. The files: `ai/dynamic/learnings.md`, `learned-patterns.md`, `feedback-learned.md`, `decisions-pending.md`, `drift-log.md`, `vocabulary.md`, and `ai/failures/_index.md`. Each declares its own fields under `## Format per entry`: judge entries by that, not by a template. Memory outside the repo is read only when the user gives `--memory-dir=<dir>`; otherwise print `NOT READ`.

## Run it

`scripts/memory-hygiene-scan.sh <root>` runs `scripts/sink-audit.py` and plain searches for states and readers. `MEMORY_DIR=<dir>` adds the outside memory. Exit 0 is clean, 1 is rows, 2 is blocked. The engine's flags: `--only=<file>:<line>` (quiet after a fix), `--entry=<file>:<line>` (one new entry against the rest, used by `/learn-from-task`), `--stuck-days=14`, `--today=<date>`, `--classes=`, `--eval-coverage` (used by `/eval`).

**Without Bash:** read each file's header, then each entry in turn with classes 1 to 7. Then open every hook, agent and command that reads these files and put class 8.

Closed entries (resolved, promoted, superseded, discarded) are history: only class 8 looks at them.

## Classes

### 1. Stale entry (KN-20)
An open entry whose cited file is gone, or whose line is past the end. Moved: repoint. Fixed: `RESOLVED` with the commit. The lesson outlived its code: `SUPERSEDED` with the reason, or cite where it holds now. Medium; low in the failures list.

### 2. Duplicate (KN-21)
Two open entries with one lesson, in the same words or others. Two sightings belong in one entry with its count raised. An index line and its topic file are not duplicates. Low.

### 3. Contradiction (KN-22)
Two entries, or an entry and `CLAUDE.md` or a rule, that cannot both be followed. Same subject and same scope? The newer explicit word of the user wins. Quote both; a second reader agrees before it is a finding. Medium; high when the other side loads every session.

### 4. No date or no source (KN-23)
"User, <date>" is a source. A month is a date. Medium without a source, low without a date.

### 5. Stuck (KN-24)
Waiting for promotion longer than 14 days; still "watching" for months; a state its file does not declare; no state where the file declares one. Was it promoted under another name, or did the owner decide not to? Low; medium past four times the limit.

### 6. Universal rule from one case (KN-25)
"Always" or "never" with one cited case. Safety and irreversible actions are fine with one. Always `unconfirmed`: narrow it, or find the second case. Low.

### 7. A lesson a tool could hold (KN-26)
It bans or requires something a search can match (an import, a call, a path), and no lint rule, hook, CI step or test names it. A convention belongs to `/align`. Medium.

### 8. A reader that cannot read the entries (KN-27)
Take the exact pattern of each hook, agent or command and try it on the real entries: a bold or listed field, a different letter case, a renamed field, a state no entry uses. A reader that filters must match every entry that carries its field; a reader of the whole file must see at least half. The site is the reader's line. Which side moved decides the fix. Medium; high when it sees none and people rely on it.

### 9. Promoted knowledge with no eval case (KN-36)
Count project patterns and rules (no `pack:` in their frontmatter) that a case in `ai/evals/cases/` guards. Name each one that has none. A count only: `/eval --coverage` grades it. Low.

## Prove it

Quote the entry and the other end. For class 8, show matched against carried. For class 7, a lint rule or test that fails on a bad line and passes on a good one. Oracles V499 to V503 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); what is not a finding in [`precedents/learning.md`](../../../../snippets/precedents/learning.md) (most used: closed entries, another codebase, index plus topic, preferences, safety lessons, declared formats). Limits per file: [`learning-sink.md`](../../../../snippets/learning-sink.md).

Never delete an entry to close a row. Write nothing. A second reader confirms high rows, or mark them `self-verified`. A secret pasted in an entry goes to security, by line, never by value.

## Output

```
<file>:<line>  medium  KN-24  <what the entry says, and what is true>. Fix: <repoint | RESOLVED by sha | merge into X | promote | fix the reader>
Classes: <each of the 9: found n | looked, none | N/A why | NOT-RUN why>   Outside memory: NOT READ
```
