# Precedents: Code quality (errors, async, types, logic, numbers, time, structure, dead code)

The verifier opens this for a code-quality candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Code quality. A match makes the candidate **Hardening** when shown with a `file:line`; the
**Flips** evidence brings it back. Numbers are stable.

## The claim, restated

- **Correctness:** when **[the entry point]** gets **[one concrete input, sequence or time zone]**, **[file:line]** gives **[the wrong result]**
  instead of **[the expected one, with its source]**, proven by a failing test. No harness: Unconfirmed, with the test written out.
- **Maintainability:** **[file:line]** moves **[a metric or declared rule]** from **[base]** to **[head]**, and makes **[a named change]** harder. Never critical.

One root cause is one finding with N places.

## Do not post

1. **Lines the diff did not touch,** unless it makes them reachable or worse. 2. **What a tool already fails in CI;** the finding is a rule off, at warn or not run.
3. **Style, naming, comments, import order,** unless a written rule asks. 4. **Advice with no defect.** 5. **"Might break something".** 6. **"Possibly undefined" from the diff alone:** search first.
7. **A line-scoped suppression with a true reason.** 8. **The change's stated purpose.** 9. **Rigour the repo does not hold elsewhere.** 10. **Lockfiles, generated, vendored.**
11. **Security, performance, database classes** when their pack is installed. 12. **Duplicates.** 13. **Praise and summaries.**

## Errors and async

14. **A declared degrade is not a swallow:** it says so in a log or metric. Flips: a write, money or access is decided on the degraded value, or it is an audit trail.
15. **`res.json().catch(() => ({}))` on an error body** thrown anyway is fine. Flips: on a success body. 16. **Parse-or-default** is fine when the default is the rule.
17. **Best-effort cleanup** with a narrow type is fine. Flips: nothing else releases it. 18. **A comment with a checkable reason** clears once checked.
19. **An outermost catch that logs and nacks or exits non-zero** is fine. Flips: it acknowledges the message.
20. **`void p.catch(log)`** is fine when no one is told the work is done. 21. **`create_task` with its reference kept** is fine. 22. **A promise collected by `Promise.all` or returned** is fine.
23. **Translating an error with its cause** is fine. 24. **An error that reaches a global filter** is handled. Flips: the filter answers success.
25. **A catch-all that rethrows the unknown** is fine; ask whether `TypeError` and cancellation leave it.

## Types and nulls

26. **A cast after a validator on every path** is fine. Flips: `safeParse` ignored, another shape, a path around it.
27. **`!` right after a check** with no `await` or callback between is fine. 28. **`assertNever`** is the control. 29. **Escapes in tests** are advisory.
30. **Casts inside one module** are erosion only. 31. **A Go assertion on a value built there** is low. 32. **An untyped library's shim** is not the project's.

## Logic, numbers, time, resources

33. **`x == null`** for both. 34. **Identity where it is meant** (enums, `is None`). 35. **Float equality of small integers.** 36. **`default` over a set the code does not own;** an owned enum is the opposite.
37. **Changing a local object.** 38. **`.sort()` on hex or ISO dates.** 39. **Go's scoped `err`.** 40. **Build-flag constants.** 41. **Hash wraparound.**
42. **Locale formatting for people,** never in protocols, file names, keys. 43. **A range rule named in the signature.** 44. **`time.Time ==`** after rounding. 45. **Naive "now" where all is UTC.**
46. **Validation generated from one schema.** 47. **A lifecycle the framework owns.** 48. **In-memory streams.**

## Proof

49. **A defect outside the diff is Pre-existing,** not refuted. 50. **The finder's failing test proves nothing when its expected value has no source.**

## Maintainability

51. **A metric alone is not a finding;** the project's threshold wins. What counts: fix history, a copy that diverged, an untested hot branch.
52. **A flat mapping switch.** 53. **Long, linear tables.** 54. **Generated code:** fix the generator. 55. **Repetition in tests.** 56. **Framework shapes.** 57. **A composition root that imports all.**
58. **Two alike blocks that are not one rule.** 59. **Plain literals** (0, 60, 404). 60. **A justified suppression.** 61. **A breach the diff did not worsen.** Flips: it leans on a known hotspot.
62. **An improvement still over the limit.** 63. **Duplication for measured speed.** 64. **A public API with no caller here.** 65. **Use by string or convention** (DI, fixtures, Celery, Rails).
66. **Entities in controllers under Active Record,** with no layered style declared. 67. **Names from an outside contract.** 68. **Files that change together by nature.** 69. **A framework's parameter list.** 70. **Fluent APIs.**

## Versions

71. **Go 1.22** gives each loop its own variable. 72. **Node 15** exits on an unhandled rejection, unless a process handler hides it again.
73. **Python 3.12** deprecates `utcnow()`. 74. **Ruff dropped `TRY200`** (use `B904`). 75. **ESLint 9.35 `preserve-caught-error`** owns lost causes when on.
76. **typescript-eslint `recommended` has no `no-floating-promises`.** 77. **golangci `std-error-handling`** hides unchecked `Close`; `default-signifies-exhaustive` hides missing cases.
78. **PHP 8 changed `==`;** Rust 1.81 sort may panic. 79. **Temporal is not in Safari.** 80. **`exhaustive-deps` fixes can loop.** 81. **Plain `detekt` skips type rules.**
82. **Error Prone and NullAway pass is no proof.** 83. **eslint-plugin-sonarjs 3 is source-available:** never copy its text.

## Shapes met in real repositories

84. **A fixed day length for an elapsed time** is right. Flips: it means "same time tomorrow", or is shown as a date.
85. **`cents / 100` for display** is right. Flips: fed back into sums, a currency without 2 decimals, or `Math.round(price * 100)`.
86. **A shared kernel everyone imports** is fine. Flips: it holds a domain rule or its changes ripple.
87. **A type-only or ORM-thunk cycle** is Hardening. Flips: module-level use of the import, a value re-exported by a barrel, decorator metadata, a boot that fails.
88. **`cache.getOrSet(key, async …)`** is awaited by its caller. Flips: a bare statement, or a helper that swallows the rejection.
89. **`void reply.send()`, `void invalidateQueries()`** belong to the framework. Flips: a domain write or payment behind `void`, or a helper that can reject.
90. **A drifted copy only its test imports** is dead code, not a live defect. 91. **A short or squashed history is not a calm repo:** report blocked, compare copies by eye.
92. **`toMinorUnits(parseFloat(v))`** is exact for a typed decimal of up to 15 digits when the converter works on the printed decimal. Flips: arithmetic on the float first, or a converter that multiplies.
93. **A `shortcut: <limit>, <when to upgrade>` comment** is a recorded choice. Flips: load past the limit, no limit named, or it drops validation, data safety, access control or accessibility.

## Do not dismiss with

"The types say it cannot be null" (types lie at every outside edge) · "the tests pass" (which time zone, order, load?) · "nobody passes that value" ·
"the other copy is the same" (diff them) · "it is logged" (then reported as success is still a swallow).
