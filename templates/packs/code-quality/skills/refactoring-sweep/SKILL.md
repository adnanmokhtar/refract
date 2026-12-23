---
name: refactoring-sweep
description: "Use to apply one named refactoring safely: split a long function or class, flatten nested ifs, group parameters, move code to the module that owns it, name a magic number, rename, encapsulate a field. Ten moves, each with when it fits, how to do it and what must stay green. Never changes behaviour. The engine of /refactor, also used by /optimize and /align-recheck."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: refactoring-sweep

Ten moves, a closed list. It changes code someone already decided to change. A sign below says **which move fits**; it is never a finding by itself. What is worth changing comes from impact: a hotspot (`architectural-diagnosis` §9), a `/quality-audit` row, the caller's request. The numbers are defaults: the project's linter limits win (`THR-FN-LEN`, `THR-COMPLEXITY`).

The align pack's `/align-fast`, when installed, does not run this: a row that needs one of these moves goes to `/refactor`. New features do not use it either.

## The 10 closure verbs

| Verb | Sign | How | Also check |
|---|---|---|---|
| `extract-method` | 30 lines or more, complexity 10 or more, or a block with its own job | outside names it reads become parameters, what it sets is returned; name it verb and noun; keep it private in the same file | early `return`, `break`, `await`, `this` and the transaction still mean the same |
| `extract-class` | three groups of methods, each on its own fields | move one group's fields and methods; the old class delegates | callers see no change; object lifetime is the same |
| `extract-param-object` | five parameters or more, or three that always travel together | one type; change every call | defaults, and named or positional calls |
| `flatten-conditional` | three nested levels or more | each level is a precondition: guards that return early. A branch per type or rule: move each body whole into a handler and look it up | order of checks; the `else`; an unknown key still does what the last branch did |
| `move-to-module` | it uses only another module's data | move it, fix every import | no new cycle; mocks and string paths that name the old file |
| `replace-magic-with-constant` | a value with a hidden meaning, or the same value and meaning twice | name it where it is used; the project's constants module if shared | two equal numbers with different meanings stay two |
| `replace-temp-with-query` | set once, used once right away, and the name adds nothing | inline it, or give the expression a function | never when it is costly, has an effect, or could change between uses |
| `replace-loop-with-pipeline` | a loop that only builds a list or a sum | `filter`, `map`, `reduce`, `find`, `some` | an `await` or early exit inside; a hot path: measure |
| `rename` | unclear, misleading or misspelt | by symbol, not by text | strings, config, docs and stored names; the old name has no hits left |
| `encapsulate` | outside code changes a field or shared global | make it private; one method named after the action | serializers and mappers that read the field |

```ts
// flatten-conditional: before
if (o) { if (o.user) { if (o.user.active) { return doWork(o); } } }
// after
if (!o?.user?.active) return;
return doWork(o);
```

## Procedure

1. Take **one** finding: the verb and its `<path:line>`.
2. The tree is clean (or `--allow-dirty`), lint, types and the file's tests are green. The branch you will touch has a test that would notice; if not, `test-shield` first.
3. Apply the move.
4. Lint, types, the scoped tests. Coverage not lower. The "also check" column.
5. Commit `refactor(<scope>): <verb>: <what>`, where the project lets you commit.
6. Look for the sign again at that place: gone.

## Hard rules

- **Same behaviour:** same input, same output and effects, same errors.
- **One verb per commit.**
- **Extraction yes, invention no.** Three of these moves create names, so "no new symbols" cannot be the rule. This is:

  > **A symbol that is an EXTRACTION of code already present in the scope is permitted. A symbol that introduces a CONCEPT not already present halts.**

  Ask: could a reader point at the lines this name now holds, in the old code? Two checks: `git diff -M` shows the body as moved, and there is no new branch, check or default.

  | Allowed | Halts |
  |---|---|
  | a block becomes a function | a base class or interface so two types can share a signature |
  | fields and their methods leave together | a manager, service or repository layer the project does not have |
  | parameters that travel together get one name | a value object with checks the parameters never had |
  | each existing branch body becomes a handler | a registry or plugin point with no second implementation today |
  | a symbol moves | a new shared folder made to hold it |

  A halt is `introduce-abstraction`: `architectural-diagnosis` and `/optimize` own it.
- **No public change:** another name or signature for callers outside is the user's decision.
- **Lines:** a few more are fine; aim for zero or fewer over the run.

## When it goes wrong

Tests red, a new cycle, or slower on a hot path with a measurement: undo it, mark the finding `halted` with the reason. A cycle means the wrong move: `decouple-cycle` in `/optimize`. An "extraction" that now validates or defaults something is a behaviour change: undo it, and decide that change by itself.
