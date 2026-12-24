# Frontend pack: authoring standard

How a file in this pack is written. Not installed into projects. A concern a skill or agent enforces has a line in `rules/frontend-principles.md`.

## Every file

1. **One home for each fact.** A check lives in its skill; others name it (`routing-scan` § 6). Nothing is said twice.
2. **A finding cites `<path:line>`,** what goes wrong for whom, and the fix in the project's own primitive. Never add a second mechanism.
3. **Any project.** No shop, app or file name. No planted fault's name or wording from a benchmark.
4. **Works with and without Bash.** A script speeds a search up; the questions alone must be enough.
5. **Section numbers and headings others cite do not change.** Search the repo before renaming one.
6. **Framework calls** come from the installed version's docs. A reference holds what moved between majors and the project's opinion, not the API.
7. Another pack's file is named with "when installed", and what to do without it.
8. Plain words, short sentences.

## Shape and size

| Kind | Holds | Limit |
|---|---|---|
| Skill | `description` that says **when** ("Use when asked to audit, review or check …"); Run; Classes: per class look for, prove, refute; Report | 1,200 words; searches in `scripts/<skill>.sh`, per-stack detail in `references/` |
| Agent | Contract block; what to read; questions; refute; output; hard rules | one page; never a skill's checklist |
| Command | steps, hard stops, report | one page; an audit page holds each class as one question |
| Rule | must and must not | about 250 words |
| Pattern | hard rule, choices, **one** code example, stack table, numbered detectors, verbs | about 700 words |
| Reference | docs address, what moved, rules, speed, search | about 400 words |

A judging agent runs on `opus`. An impact report (`api-contract-sentry`) has no verdict line.

## Adding one

- [ ] In `_topics.md`; its `fallback:` is the source file itself. No `_examples/` copy.
- [ ] In `_essentials.md` only if a minimal install needs it.
- [ ] The class is in `/frontend-audit`'s questions, and its judge is named.
- [ ] A new script prints the same hits as the search it replaces, on a fixture.
- [ ] `docs/COMMANDS.md` and the changelog.
