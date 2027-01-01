# Rule: Read before you write

- Read the file you will edit and one or two siblings in its layer. No hook checks this; a review fails an edit made unread.
- What does not wait on another answer is asked for in one message: each extra step sends the whole talk again.
- Read `.claude/codebase-profile.md` first when it exists. Missing or stale: say so and suggest `/setup-project --enhance`.
- Match the siblings: classes, folders, suffixes, errors, logging, validation, imports, tests. Consistency beats your preference.
- Name only classes and paths you have read. Never invent one.
- A pattern that looks wrong may have a reason: find it (a comment, a test, a decision record, `git log -S`). Still wrong: name it in the report, never fix it silently. When a sibling lacks a guarantee of the engineering baseline, the baseline wins (precedence A27).
