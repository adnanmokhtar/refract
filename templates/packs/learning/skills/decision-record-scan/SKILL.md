---
name: decision-record-scan
description: "Use to check decision records: one home, status, supersede links, dead ADRs cited as today's, unbuilt choices."
kind: skill
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: decision-record-scan

Finds decision records that send the reader to a dead decision, or that are written where nobody looks. The home is the folder an index or README declares, else the one with most `NNNN-*.md` files. Never assume `ai/decisions/`.

## Run it

`scripts/decision-record-scan.sh <root>` runs `scripts/adr-index.py` and plain searches for statuses, links and folders. Exit 0 is clean, 1 is rows, 2 is blocked. `--list` prints every record with its status, `--home=<dir>` sets the home, `--only=<file>:<line>` is quiet after a fix.

**Without Bash:** list every folder that holds numbered records. Read the head of each record and write down number, title, status and the records it names. Then search the knowledge files for each number that is superseded, and for `decisions/`.

## Classes

### 0. Wrong home (KN-29)
A second folder of decisions, even one with only a README or template; or an installed command, agent or hook that reads or writes a folder that is not the home. The next decision lands there and is lost. List the readers; one finding for one cause. A pointer file that says "decisions live in X" is fine. Medium; high when a file that loads every session names it.

### 1. Status (KN-28)
No status, or a word outside the project's own list (usually proposed, accepted, rejected, deprecated, superseded). A form the scan missed is not a missing status: read the file. Low.

### 2. One-way supersession (KN-28)
One record names another as its successor or predecessor and the other is silent, or is still "accepted". Superseded by nothing is the same fault. Part of a record replaced: that one is "Amended by", and the row is low and `unconfirmed`. Medium.

### 3. Superseded record cited as today's (KN-28)
A current line outside the home and the index follows a superseded, deprecated or rejected record. Fine when the line also names the successor or says it is the past; a dated file name is not a record number. Medium; high in a file that loads every session.

### 4. Chosen option nowhere in the code (KN-28)
An accepted record chose a package, store or service, and no manifest, lockfile or import has it. Reversed in code (a new record is due), not built yet (then it is proposed), or in another app? Look also for the thing used in its place. Always `unconfirmed`: the owner answers. Medium.

## Prove it

Quote both headers, or both folders and the reader's line. Oracles V504 to V506 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); what is not a finding in [`precedents/learning.md`](../../../../snippets/precedents/learning.md) (most used: options considered and not chosen, a record's context section, proposed records, "was X, now Y", partial supersession, dated names).

Never rewrite a record's decision and never write the superseding one for the user. An index that lacks rows is `knowledge-fact-scan` § 5; a number with no file is `knowledge-ref-scan` § 4. Write nothing. A second reader confirms high rows, or mark them `self-verified`.

## Output

```
<file>:<line>  medium  KN-28  <what this record or line says, and what the other end says>. Fix: <add the back link | cite NNNN | point the tool at the home | ask the owner>
Classes: <each of the 5: found n | looked, none | N/A no records | NOT-RUN why>
```
