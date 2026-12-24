# Business domains

What someone new to a business would get wrong, for 15 kinds of business. The list, the words that name each kind and the overlay hints: `_registry.md`.

`/setup-project` finds the domain in Phase 2 and fills the project's `ai/` from its folder. Projects can be several at once: a store that pays affiliates, courses sold per seat, a marketplace with its own couriers. Then all matching folders apply. If two compete for the same thing, one question settles it: "Many sellers, or one store?"

## The files of a domain

| File | Holds |
|---|---|
| `glossary.md` | entities with their states; words that get confused |
| `core-flows.md` | the main flows; what cannot be undone; what must be safe to repeat |
| `feature-checklist.md` | features by user; what v1s miss; what is over-built |
| `compliance.md` | laws with places and dates, and when they were checked |
| `stakeholders.md` | who uses it, what they want, permissions, conflicts |
| `anti-patterns.md` | mistakes an ordinary code review does not see |
| `_version.json` | version stamp |

A `factories.md` (test data builders) may be added. No domain has one today.

## Write or change one

- At most 600 words a file. Each fact once in the folder.
- Only what is special to this business. If it fits any product, leave it out.
- Concrete: states, who pays whom, what is final.
- A law or a rate needs a source checked on the day; write the date. Not checked: say so, or leave it out.
- Keep the headings `Things v1s commonly miss` and `Things often over-built`: `/suggest-features` reads them.
- Checklist items start with `- [ ]`.
- New domain: also a row in both tables of `_registry.md`. Then run `/setup-project` on a real project of that kind.
