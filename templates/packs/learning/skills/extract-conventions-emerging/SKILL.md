---
name: extract-conventions-emerging
description: "Finds the 'we always do it this way' habits the code follows five or more times and nobody wrote down, plus the ones it is split on or lacks, with counts and file:line. For /setup-project --refine Phase 2.10; feeds ai/conventions.md."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-conventions-emerging

- A pattern has a real count and 3 `<file:line>` examples. Open about 10 files for each category, group what you see, then search the whole source for the count.
- Under `min_occurrences`: `<NOT-DETECTED: <category>: <N> occurrences below threshold>`. Never round up. One beautiful example is not a convention.
- The code is split (60 to 40): it goes in `contested_conventions` with both sides and their counts. Never pick a winner.
- No common way at all is a result: `negative_findings`. It stops later phases from inventing a rule.
- Generated code, migrations and vendored code do not count.

**Inputs:** `min_occurrences` (default 5); `output_section` (default `## Conventions (emergent)`).

| Category | Ask |
|---|---|
| A. error-shape | What do handlers catch, throw, return? One shared handler? |
| B. pagination | Page and limit, cursor, keyset, or the full list? Who builds the cursor? |
| C. validation | How is it attached to body, query and response? Is the response checked at all? |
| D. logging | Which fields does every call carry? |
| E. transaction-boundary | Which layer opens it? Which never does? |
| F. async-naming | Where do background jobs live, and how are they named? |
| G. time-money-id | Type and column for money and its currency; how ids are made and stored; how times are stored and read |
| H. naming | File and class name patterns that round one missed |

Append to `.claude/_refine-extract.md`:

```yaml
extraction_date: <YYYY-MM-DD>
strong_signals: ["error-shape", "pagination", "validation", "logging", "transaction-boundary", "async-naming", "time-money-id"]
min_occurrences_threshold: 5
emergent_conventions:
  - category: <error-shape>
    pattern: <the rule in one sentence>
    occurrences: <N>
    citations: [<file:line>, <file:line>, <file:line>]
    confidence: <high (10 or more) | medium (5 to 9)>
negative_findings:
  - { category: <…>, pattern: NONE, note: <the mix, with counts> }
contested_conventions:
  - category: <…>
    options:
      - { pattern: <A>, occurrences: <N>, sample: <file:line> }
      - { pattern: <B>, occurrences: <M>, sample: <file:line> }
    note: <e.g. older code uses A, newer code uses B>
```

## Quality gate

- **STRONG**: 4 or more conventions, or 3 and at least one negative finding.
- **WEAK**: fewer than 3. Write `[REFINE-WEAK: emergent-conventions]`; `ai/conventions.md` keeps round one's.
