# Frontend pack: authoring standard

How a file in this pack is written. Not installed into projects.

1. **A page says only what a strong model does not know or would not do:** the goal, the limits, the facts it gets wrong, our own tools, what a program reads.
2. **One home for each fact.** A check lives in its skill; others name it (`routing-scan` § 6). A class that a skill or agent enforces has a line in `rules/frontend-principles.md` and a question in `/frontend-audit`, with its judge named.
3. **Any project.** No shop, app or file name. No planted fault's name or wording from a benchmark.
4. **Works with and without Bash.** The questions alone must be enough.
5. **Section numbers, class names and headings others cite do not change.** Search the repo before renaming one.
6. **Framework calls** come from the installed version's docs. A reference holds what moved between majors and the project's opinion, not the API.
7. Another pack's file is named with "when installed", and what to do without it.

A skill: goal, how to run, classes by number (the safe-looking case, the proof), report; searches in `scripts/<skill>.sh`, per-stack detail in `references/`. An agent: contract, what gets missed, limits, output; never a skill's checklist. A pattern: hard rule, choices, **one** code example, numbered detectors, verbs. A judging agent runs on `opus`. An impact report (`api-contract-sentry`) has no verdict line.

## Adding one

- [ ] In `_topics.md`; its `fallback:` is the source file itself. No `_examples/` copy. In `_essentials.md` only if a minimal install needs it.
- [ ] A new script prints the same hits as the search it replaces, on a fixture.
- [ ] `docs/COMMANDS.md` and the changelog.
