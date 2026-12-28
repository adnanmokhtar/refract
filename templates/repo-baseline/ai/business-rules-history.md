# Business rules — history (append only)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Every change to a business rule, oldest first; the rules as they are today are in `ai/business-rules.md`. Lines are never edited or removed: a rule reversed later gets a new line.

## Format

```
<YYYY-MM-DD> · added|changed|removed · <area> · <rule before> → <rule after> · <why> · <card> · <branch>
```

`—` stands for the missing side of an added or removed rule. A rule first written down from what the code already does is `added`, with `<why>` = `recorded from code`.

<!-- Entries start here. -->
