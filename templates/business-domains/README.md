# Business domains

What someone new to a business would get wrong, for 15 kinds of business. The list, the words that name each kind and the overlay hints: `_registry.md`.

`/setup-project` finds the domain in Phase 2 and copies its folder into the project's `ai/`. A project can be several at once: a store that pays affiliates, a marketplace with its own couriers. Then all matching folders apply. If two compete for the same thing, one question settles it: "Many sellers, or one store?"

## The files of a domain

| File | Holds |
|---|---|
| `glossary.md` | what gets missed about each entity, its trap states; words that get confused |
| `core-flows.md` | what must be true at each step; what cannot be undone |
| `feature-checklist.md` | features by user; reports; what v1s miss; what is over-built |
| `compliance.md` | laws with places and dates, and when they were checked |
| `stakeholders.md` | who works around it and why, permissions, conflicts |
| `anti-patterns.md` | mistakes an ordinary code review does not see |
| `_version.json` | version stamp |

A `factories.md` (test data builders) may be added. No domain has one today.

## Write or change one

- The reader is a strong model. Leave out what it knows of the trade: the checklist does not list a cart or a login. Leave out what fits any product (retries, float money, signed webhooks).
- Each fact once in the folder; a fact two domains share stands in one, the other points: `business-domains/<name>/<file>`, since the page is read from the project's copy.
- At most 450 words a file, `compliance.md` 600.
- Concrete: states, who pays whom, what is final.
- A law or a rate needs a source checked on the day; write the date. Not checked: say so, or leave it out.
- Keep the headings `Things v1s commonly miss`, `Things often over-built` (`/suggest-features` reads them) and `Reports` (`/suggest-metrics`). Checklist items start with `- [ ]`: the pack search indexes them.
- New domain: also a row in both tables of `_registry.md`.
