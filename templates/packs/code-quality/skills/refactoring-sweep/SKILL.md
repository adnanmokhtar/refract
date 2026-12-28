---
name: refactoring-sweep
description: "Applies one named refactoring without changing behaviour: split a long function or class, flatten nested ifs, group parameters, move code to its module, name a magic number, rename, encapsulate. The engine of /refactor, also used by /optimize."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: refactoring-sweep

Ten moves, a closed list, on code someone already decided to change. A sign says **which move fits**; it is never a finding by itself. The project's linter limits win over the numbers (`THR-FN-LEN`, `THR-COMPLEXITY`).

## The 10 closure verbs

| Verb | Sign | What goes wrong |
|---|---|---|
| `extract-method` | 30 lines, complexity 10, or a block with its own job | early `return`, `break`, `await`, `this` or the transaction means something else inside |
| `extract-class` | three groups of methods, each on its own fields | callers see a change (let the old class delegate); object lifetime |
| `extract-param-object` | five parameters, or three that always travel together | defaults, named or positional calls |
| `flatten-conditional` | three nested levels: guards. A branch per type: move each body whole into a handler and look it up | order of checks; the `else`; an unknown key must still do what the last branch did |
| `move-to-module` | it uses only another module's data | a new cycle; mocks and string paths that name the old file |
| `replace-magic-with-constant` | a value with a hidden meaning, or the same value and meaning twice | two equal numbers with different meanings stay two |
| `replace-temp-with-query` | set once, used once right away, the name adds nothing | never when it is costly, has an effect, or could change between uses |
| `replace-loop-with-pipeline` | a loop that only builds a list or a sum | an `await` or early exit inside; a hot path: measure |
| `rename` | unclear, misleading or misspelt | by symbol, not by text; then strings, config, docs and stored names |
| `encapsulate` | outside code changes a field or shared global | serializers and mappers that read the field |

## Procedure

One finding: the verb and its `<path:line>`. Clean tree (or `--allow-dirty`); lint, types and the file's tests green; the branch you will touch has a test that would notice, else `test-shield` first. Apply. Lint, types, scoped tests again, coverage not lower, the last column checked, the sign gone. Commit `refactor(<scope>): <verb>: <what>`, where the project lets you commit.

## Hard rules

- **Same behaviour:** same input, same output, effects and errors. **One verb per commit.**
- **Extraction yes, invention no:**

  > **A symbol that is an EXTRACTION of code already present in the scope is permitted. A symbol that introduces a CONCEPT not already present halts.**

  Could a reader point at the lines this name now holds, in the old code? `git diff -M` shows the body as moved, and there is no new branch, check or default.

  | Allowed | Halts |
  |---|---|
  | a block becomes a function | a base class or interface so two types can share a signature |
  | fields and their methods leave together | a manager, service or repository layer the project does not have |
  | parameters that travel together get one name | a value object with checks the parameters never had |
  | each existing branch body becomes a handler | a registry or plugin point with no second implementation today |
  | a symbol moves | a new shared folder made to hold it |

  A halt is `introduce-abstraction`: `architectural-diagnosis` and `/optimize` own it.
- **No public change:** another name or signature for callers outside is the user's decision.
- **Lines:** aim for zero or fewer over the run.

## When it goes wrong

Tests red, a new cycle, or slower on a hot path with a measurement: undo it, mark the finding `halted` with the reason. A cycle means the wrong move: `decouple-cycle` in `/optimize`. An "extraction" that now validates or defaults something is a behaviour change: undo it, and decide that change by itself.
