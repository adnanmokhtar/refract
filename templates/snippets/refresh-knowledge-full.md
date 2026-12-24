# /refresh-knowledge: the fix for each class

Read by `/refresh-knowledge --from-audit`. Classes are named in the five knowledge scans; V numbers are in [`proof-oracles.md`](proof-oracles.md) § Learning.

## 1. Class, fix, proof

| Class | Fix | Proof |
|---|---|---|
| KN-01, KN-02, KN-04 dead path, symbol, page | renamed: point to the successor that `git log --follow` or `git log -S` names; deleted: delete the line, or ask when it is an instruction an agent needs | V490, V491 |
| KN-03 dead command | point to the one that exists; not installed: name the pack that installs it, or remove the instruction | V492 |
| KN-05, KN-15, stale anchors, copies | `bash ~/.claude/scripts/apply-anchors.sh . --apply`, twice; never by hand | V493, V496 |
| KN-07, KN-11 wrong fact | write the lockfile's value at the source, then regenerate what derives from it | V494 |
| KN-08, KN-09 count, module map | count again and write it, with the set named and dated | V495, V498 |
| KN-12 one fact in many copies | keep it at its source, a pointer in the others; a generated copy: regenerate, twice | V496 |
| KN-13 index, digest, cheatsheet | `@knowledge-curator` mode `regenerate`, twice | V496 |
| KN-14 citation | the text moved: new line number; the text changed: check the claim, then it is KN-07 | V497 |
| KN-20 stale entry | still true: repoint; fixed: `RESOLVED → <sha>`; obsolete: `SUPERSEDED` with the reason | V499 |
| KN-21, KN-22 duplicate, contradiction | merge into the older entry with both citations; only the user's newest explicit word settles a contradiction, the other side becomes `SUPERSEDED → <date>` | V500 |
| KN-23, KN-24, KN-25 source, stuck, one case | add date, source, citation; `/promote-pattern` or `/promote-decision`, or record why not; narrow the rule | V501 |
| KN-26, KN-36 no enforcement, no eval | hand off: a convention to `/align`; a hook, lint rule or test to `/add-feature`, failing first; a case to `/eval --seed` | V502 |
| KN-27 reader cannot read | make the entries follow the declared format, or make a project hook read it; a reader the framework ships is fixed by its update and `/setup-project --refresh` | V503 |
| KN-28 links, dead decision cited | add the missing `Superseded by`, `Supersedes`, or `Amended by` for a part; cite the successor | V504, V505 |
| KN-28 chosen option absent | stop: a new decision or a code change is the user's | V506 |
| KN-29 decisions home | point the project's own readers at the home `adr-index.py --list` finds; an installed command comes right with `/setup-project --refresh` | V505 |
| KN-31, KN-32 load | move detail to a file read when needed; scope a rule with `paths:`; add `@AGENTS.md` to `CLAUDE.md`, and measure again | V507, V508 |
| KN-18 approval hash | a person reads the changed file and approves it again; never re-stamp it for them | none |
| KN-19 old profile | the default mode of this command | V509 |
| KN-35 hidden characters | delete the characters after security has looked at the line | none |

## 2. Ledger, filled

```
| Finding | Class | Probe before | Remedy | Probe after | Root cause (--expand) | Twice | State |
|---|---|---|---|---|---|---|---|
| K-01 | KN-07+13 | knowledge-facts --only a.md:20 exit 1 | profile right; apply-anchors ×2 | exit 0 | 0 of 177 | identical | closed |
| K-07 | KN-28 | adr-index --only 0009-x.md:4 exit 1 | none | none | none | none | STOP: chosen option absent (user) |
```
