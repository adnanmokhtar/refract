---
name: knowledge-fact-scan
description: "Checks facts in AI files against the lockfile and the code: database engine, id scheme, versions, counts, module map, cited lines, stale copies. For an agent that writes for the wrong stack. Not for names that do not exist (knowledge-ref-scan)."
kind: skill
pack: learning
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: knowledge-fact-scan

The usual story: the project changed its database, id scheme or framework, the main file was updated, and a hundred copies were not. A finding quotes the claim and the truth beside it, and says how many places repeat it.

## Run it

`scripts/knowledge-fact-scan.sh <root>` runs `scripts/knowledge-facts.py` and plain searches for engine words, id words and citations. The `truth` lines at the top say which lockfile was read and what it holds; `UNREAD` there means the class is `NOT-RUN`, never consistent. Exit 0 is clean, 1 is rows, 2 is blocked. `--only=<file>:<line>` is quiet after the fix; `--expand` lists every place. It does not read `.claude/skills/*-facts/SKILL.md`: check those by hand.

**Without Bash:** write down the truth first, from the lockfile, version pins, compose file and one entity: engine, ORM and driver, id scheme, package manager, runtime, framework majors, ports. Then read every knowledge file against that list, installed agents, rules and skills included. Search for the names of the engines and id schemes that are NOT yours.

Never state a version, an engine or a count from memory.

## Classes

1. **Fact against the lockfile (KN-07).** One major in the lockfile or several? A second store beside the main one? A correction, a plan, a list of what a tool supports? A major inside the `engines` range is fine. Medium; high for engine or id scheme in a file that loads or in an anchor block, since the agent writes code from it.
2. **Count or range (KN-08)** of a named set that the tree disagrees with. "About", "last six", or a dated count is fine. Low; medium in a file that loads.
3. **Module map (KN-09).** A module folder with five or more tracked files that `ai/modules.md` and `ai/architecture.md` never name. A summary row (`features/*`) names it. Medium.
4. **One key, two values (KN-11).** A manifest decides: the wrong side is a class 1 row and this is the same finding. Fine: ports per environment, a nearer `AGENTS.md` overriding the root on purpose, two apps with two test runners. High for engine and id scheme, else medium.
5. **Derived file behind its source (KN-13).** Compare content, never dates. A line that exists only in the derived file is a hand edit: put it in the source first (`@knowledge-curator` § 8), since regenerating would delete it. Medium; high for a set of anchor blocks.
6. **Citation that no longer supports the claim (KN-14).** Open each `path:line`. The code moved: repoint. The code changed: check the claim again. The names are absent but nothing contradicts: `unconfirmed`. Medium; low when the claim is still true.
7. **One fact in many copies (KN-12).** One cause is one finding that lists every place; the fix is the source or the generator, never each copy. Also the same paragraph pasted in two files that load. Low.

## Prove it

Quote both ends; for counts show the listing; for derived files regenerate twice, the second run changes no byte. Oracles V494 to V498 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); what is not a finding in [`precedents/learning.md`](../../../../snippets/precedents/learning.md). Conventions the code stopped following: `/align`, `/detect-drift`.

A second reader confirms high rows, or mark them `self-verified`. Write nothing in the repo.

## Output

```
<file>:<line>  high  KN-07  "<the claim>" against <path:line> "<the truth>". Also: <n places>. Fix: <the value | regenerate from X>
Classes: <each of the 7: found n | looked, none | N/A why | NOT-RUN why>
```
