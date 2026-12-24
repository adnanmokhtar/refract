---
name: extract-conventions-emerging
description: Use in /setup-project --refine Phase 2.10 to find conventions the code follows five or more times that nobody wrote down (error shape, paging, validation, logging, transactions, background jobs, time, money, ids, naming), plus the contested and the missing ones, into `.claude/_refine-extract.md`.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-conventions-emerging

Finds "we always do it this way" rules that no tool checks. Feeds `ai/conventions.md`.

## Mechanical halt

- A pattern has a real count and 3 `<file:line>` examples. No "most controllers", "roughly always".
- Under `min_occurrences`: `<NOT-DETECTED: <category>: <N> occurrences below threshold>`. Never round up. One beautiful example is not a convention.
- The code is split (60 to 40): it goes in `contested_conventions` with both sides and their counts. Never pick a winner.
- Generated code, migrations and vendored code do not count.

## Inputs

`min_occurrences` (default 5); `output_section` (default `## Conventions (emergent)`).

## Procedure

### Step 1: Look at each category
Open about 10 files for each, group what you see, then search the whole source for the count.

| Category | Ask |
|---|---|
| A. error-shape | What do handlers catch, and what do they throw or return? Is there one shared handler? |
| B. pagination | Page and limit, cursor, keyset, or the full list? Who builds the cursor? |
| C. validation | Which library, and how is it attached to body, query and response? Is the response checked at all? |
| D. logging | Which logger, and which fields does every call carry? |
| E. transaction-boundary | Which layer opens it? Which never does? |
| F. async-naming | Where do background jobs live, and how are they named? |
| G. time-money-id | Type and column for money and its currency; how ids are made and stored; how times are stored and read |
| H. naming | File and class name patterns that round one missed |

### Step 2: What is missing
A category with no common way is a result: `negative_findings`. It stops later phases from inventing a rule.

### Step 3: Append to `.claude/_refine-extract.md`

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
