# Business rules — the current state (Tier 2)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

The rules the product applies **today**, one line each, with where the code enforces them. Read before analysing a task, asking the owner, or calling something a defect: a rule here is the business's decision and outranks how this kind of business usually works.

Last updated: <YYYY-MM-DD>

> **How this file stays true** (`.claude/templates/snippets/study-before-build.md` § 8):
> - A task that adds, changes or removes a rule edits it **here, in place**, in the same change, and appends one line to `ai/business-rules-history.md`. The old wording never stays beside the new one.
> - An area nobody has written yet is filled the first time a task touches it, read from the code, in that task's commit (logged as `recorded from code`).
> - Each rule cites where it is enforced (`file:line`), or says `not enforced`.

## Format

```
### <Area> (orders, stock, shipping, wallets, permissions, merchants, …)
- <the rule, one plain line> — <file:line> · since <date> (<card or PR>)
```

<!-- Areas start here. Add one `### <Area>` section the first time a task touches the area. -->
