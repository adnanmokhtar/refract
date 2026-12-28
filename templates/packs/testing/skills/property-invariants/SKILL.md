---
name: property-invariants
description: "Finds rules that hold for every input of a pure function (parser, encoder, sort, money split) and writes property-based tests for them. For a serialize and parse pair with no round-trip test, or example tests only. Not for code with side effects."
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# property-invariants

`parse(serialize(x)) == x` must hold for every `x`, not the three someone typed.

## Find candidates

`bash <this skill's base directory>/scripts/property-invariants.sh <root>`. Group 0: the property framework the repo has, and the tests that use it. Group 1: a function and its inverse in one file; `property=no` is a candidate. It misses two `to*` functions that undo each other, a codec split over two files, and class methods: read the money, parsing and wire modules.

| Rule | State it as |
|---|---|
| Round trip (encode, serialize, to and from) | `decode(encode(x)) == x` |
| Same twice (normalise, dedupe, clamp) | `f(f(x)) == f(x)` |
| Order does not matter (merge, union) | `f(a, b) == f(b, a)` |
| Always true of the result (sort, split, balance) | the same items, sorted; the parts add up to the whole; never below 0 |
| Agrees with a slow, plain version | `fast(x) == plain(x)` |
| Agrees with a small model (cache, queue, allocator) | after every command, the model and the system match |

Read both halves before you state it: `toDay` and `fromDay` drop the time, so there is no round trip. **It must be pure and defined for every input you generate:** a clock, a random source, the environment or a global is passed in first.

## Write the test

1. The framework the repo pins; else propose one and say so, never add it silently: fast-check (JS, TS), Hypothesis (Python), jqwik (Java, Kotlin; read its licence first, 1.10 is reported to limit AI-written tests), ScalaCheck, proptest (Rust), `pgregory.net/rapid` (Go; the standard `testing/quick` cannot shrink), StreamData (Elixir), Hedgehog or QuickCheck (Haskell).
2. Generate the real range: empty, very long, unicode, zero, negative, the largest value. A generator of small numbers passes and proves nothing. Stay inside what the function accepts.
3. **The framework must shrink the failing input and print its seed.** Pin each found case as a fixed example (`@example`, `@Seed`, the saved cases file).
4. Floats: a tolerance, or the text form. A slow plain version: limit the size, or a later CI step.
5. For state: a plain map or list as the model, each command with what it needs and what must be true after; the framework chooses the order.

Stop when a candidate has no `path:line` or no rule written as code, when shrinking is off or the seed is not printed, or when you have not checked that the function is pure. In an audit this skill only lists candidates; they are never findings.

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
