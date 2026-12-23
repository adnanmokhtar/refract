---
name: property-invariants
description: Use when a pure function (parser, encoder, formatter, sort, money split) has only example tests, or a serialize and parse pair has no round-trip test. Finds rules that must hold for every input and writes property-based tests for them. Not for code with I/O or side effects.
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# property-invariants

`parse(serialize(x)) == x` must hold for every `x`, not the three someone typed. This skill finds such rules and lets a generator look for the input that breaks them.

## Find candidates

`bash <this skill's base directory>/scripts/property-invariants.sh <root>` (installed as `.claude/skills/property-invariants/scripts/`). Group 0: the property framework the repo has, and tests that already use
one. Group 1: a function and its inverse in one file; `property=no` is a candidate. No Bash: Grep for the pairs below. The rest is found by reading the money, parsing and wire
modules; the script misses two `to*` functions that undo each other, a codec split over two files, and class methods.

| Rule | Looks like | State it as |
|---|---|---|
| Round trip | encode and decode, serialize and parse, to and from | `decode(encode(x)) == x` |
| Same twice | normalise, dedupe, clamp | `f(f(x)) == f(x)` |
| Order does not matter | merge, union, add | `f(a, b) == f(b, a)` |
| Always true of the result | sort, split, balance | sorted and the same items; the parts add up to the whole; never below 0 |
| Agrees with a slow, plain version | an optimised function | `fast(x) == plain(x)` |
| Agrees with a small model | a cache, a queue, an allocator | after every command, the model and the system match |

Read both halves before you state it. `toDay` and `fromDay` drop the time: no round trip there. **It must be pure and defined for every input you generate:** a function that reads the clock, a random
source, the environment or a global needs that passed in first.

## Write the test

1. Use the framework the repo pins; else propose the usual one and say so, never add it silently: fast-check (JS, TS), Hypothesis (Python), jqwik (Java, Kotlin; read its licence first, 1.10 is reported to limit
   AI-written tests), ScalaCheck, proptest (Rust), `pgregory.net/rapid` (Go; the standard `testing/quick` cannot shrink), StreamData (Elixir), Hedgehog or QuickCheck (Haskell).
2. Write the rule as code over generated inputs, never as "should round-trip".
3. Generate the real range: empty, very long, unicode, zero, negative, the largest value. A generator of small numbers passes and proves nothing. Stay inside what the function accepts, or it fails on input it is right
   to refuse.
4. **The framework must shrink the failing input and print its seed.** A failure nobody can repeat is worse than no test. Pin each found case as a fixed example (`@example`, `@Seed`, the saved cases file).
5. Floats: compare within a tolerance or through the text form. A slow plain version: limit the size, or run it in a later CI step.
6. For something with state: a plain map or list as the model, each command with what it needs and what must be true after, and let the framework choose the order.

## Stop when

- a candidate has no `path:line` or no rule written as code;
- shrinking is off, or the seed is not printed;
- you have not checked that the function is pure.

In an audit this skill only lists candidates; they are never findings.

## Output

```
Property candidates: 2 (1 already has a property)
ROUND-TRIP
  src/codec.ts:44 encode / src/codec.ts:71 decode
    Rule: for every msg, decode(encode(msg)) equals msg. Today: 2 example tests.
    Generator: fc.record over the Message schema. Shrink: built in. Seed: printed on failure.
INVARIANT
  src/ledger.py:88 apply_transaction
    Rule: after any order of deposits and withdrawals the balance is never below 0. Model: a running int. Hypothesis RuleBasedStateMachine.
```

Did any test run the line → `coverage-gap`. Would an assertion catch a break → `mutation-probe`. Does it hold on the inputs nobody typed → here.
