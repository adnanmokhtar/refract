---
name: change-brief
description: "Writes or checks the change brief of a commit or PR: what, why this shape, edge cases, blast radius, verified by. Only someone who understands the change can fill it (\"explain this change before I commit\"). Run by /pre-commit and /review-changes."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: change-brief

If you cannot explain the code, it does not merge. An agent that wrote a change writes its brief in the same turn, from what it actually did.

**Needed** for more than 20 changed lines; a new package, public name or abstraction; a touch on network, database, queue, files, sign-in, payments or tenant scope; a changed error path, default or permission. **Not** for typos, comments, formatting, pure renames, lockfiles or regenerated files.

## The five fields

In the commit body, or the PR description when there are several commits. Field names are literal: the check searches for them.

```text
What:           <1 or 2 lines: what someone can now observe, not the file list>
Why this shape: <the convention, sibling or decision it follows (<path:line> or ADR-NNN),
                 or the other option and why it lost>
Edge cases:     <error, empty, null, concurrent, timeout paths it handles, each <path:line>;
                 or "none touched: <reason>">
Blast radius:   <who uses this: callers, endpoints, screens, each <path:line>;
                 or "module-local: no external consumers (grepped <symbol>)">
Verified by:    <command run and what it printed: "pnpm test orders → 47 passed">
```

| Size (`git diff --stat`) | Blast radius | Edge cases |
|---|---|---|
| up to about 50 lines | every public name touched, each user at `<path:line>` | every I/O call and condition |
| up to about 300 lines or 5 files | every **exported** name touched, each user at `<path:line>` | every I/O call and every condition off the happy path |
| larger | by module: who now depends on it and what it now depends on, with the import line; then users of exported names whose **shape** changed, or say none did | the unhappy paths of the files that carry the change; the rest in one line |

A long `What` means the change does more than one thing: say so, and split it.

## Mode A: write it

Read the whole diff. No convention, sibling or decision fits **Why this shape**: stop, it is a new pattern and needs a decision before it merges. An I/O call with no error path is fixed now, not described as missing. **Verified by** is run now, with the real result pasted.

## Mode B: check it

Fail on the first that does not hold, naming the field and what would fix it:

1. A change that needs a brief has one, with all five fields filled.
2. None of: `should work`, `looks good`, `standard approach`, `as requested`, `straightforward`, `simple change`, `minor tweak`, `various`, `etc.`, `and so on`, `n/a`.
3. `Why this shape`, `Edge cases` and `Blast radius` each hold a `<path:line>`, an ADR, or one of the two fixed sentences above. **Open one of each and look:** it exists, and it belongs to this diff.
4. `What` says what behaves differently. "Updated OrderService" repeats the diff.
5. `Blast radius` fits the size: a list of names on a large diff, or a module line on a small one, fails.
6. `Verified by` is a command or action **and** its result. When an agent wrote the change, the command appears in what it really ran.

Answer `PASS`, or `FAIL: <field>: <fix>`. The change waits for `PASS`.
