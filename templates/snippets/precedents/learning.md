# Precedents: Learning (what agents are told: references, facts, memory, ADRs, loading)

The verifier opens this for a knowledge candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Learning. A match clears the candidate unless the **Flips** evidence is shown with a `file:line`, an engine row or a lockfile line.
Numbers are stable. Human docs are documentation's; a convention the code contradicts is align's; a secret or hidden text is security's.

## The claim, restated

> **[knowledge file:line, and whether it loads every session]** states **[a path, symbol, command, engine, count, ADR status, lesson]**, while **[`git ls-files`, the lockfile,
> the cited line, the ADR]** says **[the other value]**, so an agent **[opens a missing file / writes for the wrong engine / follows a dead decision]**.

Both ends quoted is enough for a dead reference or a wrong fact. A contradiction, near-duplicate or over-general lesson needs two readers of both quotes.

## Scope

1. **Ignored or generated paths** are information. Flips: said to be committed, or a command reads it. 2. **Rejected ADR options** are absent by nature.
3. **Dated records are not drift** (audits, incidents, runs, changelogs, an ADR's Context). 4. **Placeholders and shape examples** (`OrderRow.tsx` in a naming rule).
5. **A symbol no commit ever held** is external. Flips: it is qualified with a module of this repo. 6. **A short path that matches one file** is an abbreviation; two matches ask for the full path. Resolve tsconfig aliases first.
7. **Planned content and files a command will write.** Flips: told to read it now. 8. **Another codebase's paths** (`v1`, legacy, a porting ledger). 9. **Values that name their environment.** 10. **Example names in a generic pack body;** only the project block makes claims.

## Facts

11. **Check case with `git ls-files`;** macOS hides a case rename. 12. **A name only in a comment is not present.** 13. **An edit is not a review:** freshness comes from content, never mtime.
14. **"Postgres, not MySQL", "was X, now Y"** are right; the stale copies elsewhere are the finding. 15. **The nearest file wins by design.** 16. **`@AGENTS.md` or a symlink** is how it loads; a hook that prints it again is a duplicate. Neither: Unconfirmed (a user setting may load it).
17. **N copies from one source are one finding.** Fix the source.

## Memory, loading, text

18. **An index line and its file** are no duplicate. 19. **A decision or preference with no code** is never stale by code. 20. **One incident is enough for a safety lesson** (delete, production, secrets, money, tenancy).
21. **HTML comments in `CLAUDE.md` are stripped:** count what loads. 22. **Rules with `paths:` load on match; `globs:` is not read,** so such a rule always loads.
23. **A command may be global, from a plugin or built in.** 24. **A sink's own format block is its contract;** the reader that ignores it is at fault. 25. **An ignored session file** is absent on a fresh clone. 26. **Bidi marks in Arabic or Hebrew** are fine; overrides elsewhere go to security.

## From a real repository

27. **A citation that resolves may not support the claim:** read the line. A line that says neither value, while the claim matches the lockfile, is Unconfirmed.
28. **A count needs its set named.** "About 40" and "as of" are never checked. 29. **A partial supersede** leaves the ADR Accepted; add `Amended by`. 30. **A dated file name** is no ADR citation.
31. **A drift entry quotes both sides;** it is not a rule. 32. **One missing generated file cited 297 times** is one cause. 33. **A command in a shell comment is prose.**

## Do not say

"It is only documentation" (it loads every session and an agent acts on it) · "177 findings" (one cause) · "the citation resolves, so it is fine" (§ 27) · "the setup audit passed" (it checks names, not facts) · "the hook is silent" (does it read this format?).
