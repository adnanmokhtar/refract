---
name: extract-base-class-idiom
description: "Writes ai/patterns/<unit>.md for one unit three or more files depend on (base class, hook, wrapper component, shared service): what it does by itself, how to use it, how to get round it, what went wrong. For /setup-project, /refresh-knowledge."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-base-class-idiom

A developer who reads the page and the unit can write a new dependent without asking. What it must bring out is what cannot be seen at the place of use: what the unit does **without being asked**, and what stops being done when somebody goes round it.

- Every method, prop, option, hook, behavior and pitfall cites `<path:line>` in code you read. A pitfall cites a commit, a line in `ai/failures/`, or a comment in the code; never "common mistakes".
- No advice that would fit any project, no method that is not on the unit, no count nobody ran. A section with no evidence is left out: `<NOT-DETECTED: <reason>>`. Never fill one because the outline has it.

**Inputs:** `unit_path` (older name: `base_class_path`); `unit_kind`: `base-class` (default), `composable`, `wrapper`, `service`, `type-primitive`; `topic_spec` (optional: the pattern's entry in `_topics.md`, with its sections); `output_path`, e.g. `ai/patterns/data-access.md`.

| `unit_kind` | A dependent is | What it configures | What it changes | Also write down |
|---|---|---|---|---|
| `base-class` | an extender (`extends X`, `(X)`, `: X`) | overridable properties | protected methods | |
| `composable` | a caller | the options it takes | callbacks, returned state | where it may be called (setup or render, not in a condition, not after an await) |
| `wrapper` | a place that uses it | props with defaults, those that default to true above all | slots, children, events | which raw element it wraps and what it adds: using the raw one directly is the usual drift |
| `service` | an importer | constructor or env options | collaborators passed in | one instance or one per request; caching |
| `type-primitive` | a place that fills it in | type parameters | members to supply | rules the compiler does not check |

## Procedure

1. **The unit**, whole; over 2,000 lines, signatures and settings. What it does by itself (tenant filter, soft delete, audit, cache, translation), and the ways round that (`*Raw`, `getBuilder`, `withDeleted`).
2. **Every dependent**, counted by file:
   ```bash
   git grep -lE '(extends|implements|:) +<Name>([^A-Za-z0-9_]|$)|\(<Name>[,)]'   # base-class; drop hits that are only a type
   git grep -lwE '<Name>'                                                       # other kinds; then keep files that use it, not only import it
   ```
   For a wrapper count tags too. **Fewer than three: write nothing, say so, stop.**
3. **Read 3 to 5 in full**: the smallest, the most customized, and one that does something unusual. Always give the total: `<N> of <M> extenders`. A line about all of them rests on the sample: `[inferred: <basis>; sampled <N>/<M> extenders]`.
4. **Collaborators** in its public or protected signature: under 50 lines and used once or twice, describe them here. Three or more implementations, used by two or more units, or over 100 lines: its own pattern file, done after this one and linked.
5. **Pitfalls**: `git log --all --oneline -S "<Name>"`; `NEVER`, `HACK`, `WORKAROUND` comments; tests named "should not …"; `.claude/rules/`; `ai/dynamic/feedback-learned.md`; `ai/failures/`. A composable called from a wrong place today: cite that file.

### Step 6: Write the pattern
A pattern file of 30 lines or more is already there: keep its sections, names, order and tone, update the facts inside, add new sections at the end. Else this outline, its sections renamed to fit the kind ("Props" for a wrapper, "Options" for a composable, "Slots and events", "Callbacks").

```markdown
# <BaseName><Generics> Pattern

## Overview
<What it does, where (`file:line`), how many dependents, `<N> of <M> sampled`. A wrapper: what it wraps and adds.>

## Type parameters
| Param | Represents |

## Configuration surface (override these in your subclass)
| Property | Type | Default | Purpose |

## The protocol: public methods extenders and callers use
| Method | Purpose | Returns |

## Override hooks: protected methods you can customize
| Method | When called | Default behavior | Override when |

## Automatic behaviors (do not write these again)
1. **<Name>** (`<file:line>`). Does: <…>. Bypass: <method, when right>. Never bypass when: <what breaks>.

## Escape hatches
- `<method>`: <when>. Not applied for you: <tenant filter, soft delete, …>.

## Examples from this codebase
- **Smallest**: `<path>`. **Most customized**: `<path>`. **Unusual**: `<path>`, because <reason>.

## Pitfalls observed in this codebase
- <mistake>: <what broke> (`<file:line>` or commit). Do <this> instead.

## When NOT to use this unit

## Related patterns + ADRs
```

Before writing, look up every method, property and path once more. No empty section and no `_TBD_`: a section that fails is written once more, then left out: "section X omitted: no signal".

## Output

```
Authored <output_path> (unit_kind: <kind>): <N> of <M> <dependents> sampled, <A> automatic behaviors, <P> pitfalls cited, <Q> escape hatches.
```

A wrapper that adds nothing to what it wraps: say it could be deleted.
