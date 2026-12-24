---
name: extract-base-class-idiom
description: Use in /setup-project Phase 2.5 and 4.2a, or /refresh-knowledge, to write ai/patterns/<unit>.md for one unit three or more files depend on (base class, composable or hook, wrapper component, shared service, generic type). Reads the unit and its dependents and documents its protocol, automatic behaviors, escape hatches and pitfalls.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-base-class-idiom

Writes one pattern file from the real code, so that a developer who reads it and the unit can write a new dependent without asking.

## Premise

- Read the whole unit, every sampled dependent and every collaborator you cite before writing.
- Every method, prop, option, hook, behavior and pitfall cites `<path:line>`.
- A pitfall cites a commit, a line in `ai/failures/`, or a comment in the code. Never "common mistakes".

## Mechanical halt

Do not write a section holding "use parameterized queries", "follow framework conventions", `<EntityType>` left unfilled, a method that is not on the unit, or a count nobody ran. Write it again from the code or leave the section out: `<NOT-DETECTED: <reason>>`. Never fill a section because the outline has it.

## Inputs

- `unit_path` (older name: `base_class_path`).
- `unit_kind`: `base-class` (default), `composable`, `wrapper`, `service`, `type-primitive`.
- `topic_spec` (optional): the pattern's entry in `_topics.md`, with its sections.
- `output_path`, e.g. `ai/patterns/data-access.md`.

| `unit_kind` | A dependent is | What it configures | What it changes | Also write down |
|---|---|---|---|---|
| `base-class` | an extender (`extends X`, `(X)`, `: X`) | overridable properties | protected methods | |
| `composable` | a caller | the options it takes | callbacks, returned state | where it may be called (setup or render, not in a condition, not after an await) |
| `wrapper` | a place that uses it | props with defaults, those that default to true above all | slots, children, events | which raw element it wraps and what it adds: using the raw one directly is the usual drift |
| `service` | an importer | constructor or env options | collaborators passed in | one instance or one per request; caching |
| `type-primitive` | a place that fills it in | type parameters | members to supply | rules the compiler does not check |

If the file is not that kind, change the kind and start again.

## Procedure

### Step 1: Read the unit
Signature and type parameters; public surface; what dependents override or pass in; settings with defaults; start-up and teardown; what it does without being asked (tenant filter, soft delete, audit, cache, translation); and the ways round that (`*Raw`, `getBuilder`, `withDeleted`). Over 2,000 lines: read signatures and settings, skip private bodies.

### Step 2: Find every dependent
```bash
git grep -lE '(extends|implements|:) +<Name>([^A-Za-z0-9_]|$)|\(<Name>[,)]'   # base-class; drop hits that are only a type
git grep -lwE '<Name>'                                                       # other kinds; then keep files that use it, not only import it
```
Count files, once each. For a wrapper count tags too. An import with no use does not count. **Fewer than three: write nothing, say so, stop.**

### Step 3: Read 3 to 5 dependents in full
The smallest, the most customized, and one that does something unusual. All the same: read one and say so.

Always give the total: `<N> of <M> extenders`. A line about all of them ("every subclass sets X") rests on the sample: `[inferred: <basis>; sampled <N>/<M> extenders]`.

### Step 3.5: Collaborators
For each project type in its public or protected signature: read it. An interface: its methods and one or two implementations. Under 50 lines and used once or twice: describe it here. Three or more implementations, used by two or more units, or over 100 lines: its own pattern file, done after this one and linked.

### Step 4: Automatic behaviors
For each: what it does, where (`file:line`), how to switch it off, when that is right, and what breaks when it is not.

### Step 5: Pitfalls
```bash
git log --all --oneline -S "<Name>"
```
Fix commits; `NEVER`, `DON'T`, `HACK`, `WORKAROUND` comments; tests named "should not …" or "regression"; `.claude/rules/`; `ai/dynamic/feedback-learned.md`; `ai/failures/`. A composable called from a wrong place today is a pitfall: cite that file.

### Step 5.5: A pattern file is already there
30 lines or more: keep its sections, their names, order and tone, and update the facts inside. New sections go at the end. Shorter: use the outline below.

### Step 6: Write the pattern
Rename sections to fit the kind ("Props" for a wrapper, "Options" for a composable, "Slots and events", "Callbacks"). Rename, do not drop.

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

### Step 7: Check before writing
- Every method and property is in the file; every path exists; every pitfall has its evidence.
- No advice that would fit any project. No empty section and no `_TBD_`: leave it out.
- A section that fails is written once more, then left out: "section X omitted: no signal".

## Output

```
Authored <output_path> (unit_kind: <kind>): <N> of <M> <dependents> sampled, <A> automatic behaviors, <P> pitfalls cited, <Q> escape hatches.
```

A wrapper that adds nothing to what it wraps: say it could be deleted.
