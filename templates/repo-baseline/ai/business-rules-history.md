# Business rules — history (append only)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Every change to a business rule, oldest first. `ai/business-rules.md` holds the rules as they are
today; this file holds how they got there: who changed what, when, and why. Lines are never edited
or removed. A rule reversed later gets a new line.

## Format

```
<YYYY-MM-DD> · added|changed|removed · <area> · <rule before> → <rule after> · <why> · <card> · <branch>
```

For an added rule, `<rule before>` is `—`. For a removed rule, `<rule after>` is `—`. A rule first
written down from what the code already does is `added`, with `<why>` = `recorded from code`.

<!-- Entries start here. -->
