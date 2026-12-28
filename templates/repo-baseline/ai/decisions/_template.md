# ADR <NNNN> — <decision title>

Date: <YYYY-MM-DD>
Status: Proposed | Accepted | Deprecated | Superseded by ADR-<NNNN>

## Context

What's the problem? What constraints exist? What forced this decision (incident, scaling, regulation, vendor change)?

**The evidence:** the measured number, its source (a metric, a profile, an incident, a bill) and the target it misses. "We need scalability" alone is not a context. When a decision card came first (`.claude/templates/snippets/decide-before-change.md`), this ADR is that card written out.

## Decision

What did we decide? **One sentence at the top.** Then elaborate.

## Consequences

### Positive
- <benefit>
- <benefit>

### Negative
- <cost>
- <new constraint we're now living with>
- <what this delays — the work that waits while it is built>

### Neutral / trade-offs
- <thing that changes but isn't strictly better or worse>

## Alternatives considered

### Option 0: leave it as it is
- What happens if nothing changes: <the number now, and at the expected growth>
- Why rejected: ...
(When `decide-before-change.md` § 4 drops option 0 — a security, data-loss or correctness defect, a new project, or the how of a feature already approved — write `n/a — <why>` here.)

### Option A: <name>
- Pros: ...
- Cons: ...
- Why rejected: ...

### Option B: <name>
- Pros: ...
- Cons: ...
- Why rejected: ...

## Implementation notes (optional)

Brief pointers to where this decision lives in code: paths, modules, key configs.

## Review triggers

When should we re-open this ADR?
- <metric breach>
- <vendor change>
- <regulation change>
- <scale threshold>

## See also

- ADR-<NNNN> — related / predecessor / superseded
- `ai/patterns/<pattern>.md` — pattern that implements this
- `.claude/rules/<rule>.md` — rule that enforces this
- External reference: <link>

---

**Using this template:** copy it to `<NNNN>-<slug>.md` with the next number. Fill every section; one that does not apply says `N/A — <why>`. `Proposed` while in review, `Accepted` on merge. Never edit an accepted ADR: supersede it, and set `Status: Superseded by ADR-XXXX` on the old one.
