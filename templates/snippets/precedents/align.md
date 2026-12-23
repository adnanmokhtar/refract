# Precedents: Align (a declared convention that live code does not follow)

The verifier opens this for an align candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Align. Align never invents a convention or picks a winner by counting. A match makes the candidate
**Hardening** unless the **Flips** evidence is shown with a `file:line`, a config line or a run. Numbers are stable.

Other packs grade their own classes, and align only closes an exact replacement: tokens (ui-ux), layers and copies (code-quality), envelope and
paging (backend), copy and accessibility (frontend). Security, performance, database and error rows are never align's.

## The claim, restated

> At **[path:line, live code]** the code does **[the shape]**, while **[a rule at `error` in that file's resolved config, or a written line, quoted]**
> declares **[the other shape]** for that scope, with no documented exception.

No quoted source, no finding. The sources, strongest first:

| Tier | Source | Gives |
|---|---|---|
| T1 | a rule at `error` in a package CI lints | a finding |
| T2 | a line a person wrote: conventions, ADR, CONTRIBUTING, glossary | a finding |
| T2g | a line setup generated from counts | a proposal, Unconfirmed until a person ratifies it |
| T3 | `@deprecated`, "use X" | as T1 or T2 when written |
| T4 | a majority | never a finding |
| Contested | a recorded split | a report only |

## The oracle

1. **A majority is not an oracle,** even at 95%. It gives a question: ratify? Flips: a person writes it down.
2. **A rule at `error` counts without prose.** At `warn`, `off` or unlinted it is declared, not enforced: report the doc, not the site.
3. **A reasoned exception is no finding** (a suppression that cites an ADR or ticket, an `allow` entry, a baseline row). Report only growth. Flips: the id resolves to nothing.

## Tokens

4. **Token definitions are the source.** 5. **Not covered by design:** `0`, `auto`, `100%`, `1px`, `transparent`, `calc()`. 6. **Cannot use tokens:** HTML email, SVG art, canvas, print, PDF, native config, vendor overrides.
7. **A literal with no exact token is a design decision,** never an automatic fix.

## Wrappers and boundaries

8. **The wrapper's own code, stories and tests may use the raw primitive.** 9. **A capability the wrapper lacks is a gap in it:** name the missing prop.
10. **Composition roots may cross layers.** 11. **Tests may import internals,** unless the rule forbids it. 12. **Type-only imports** break no runtime rule, unless the rule counts types.

## Names and copy

13. **Framework names win** (`page.tsx`, `conftest.py`, `_test.go`). 14. **Not copy:** logs, enum values, test ids, routes, flag keys, event names, brands.
15. **Names fixed outside are contract:** JSON fields, columns, env vars, generated clients. A rename needs an ADR.

## Frozen code and stale docs

16. **Generated, vendored and frozen code** is out of scope. Flips: its deletion date has passed. 17. **Shapes split by context** (server or client, edge or node, `/v1`) are not drift.
18. **A stale document loses to consistent code:** 80% of sites and 90% of files from the last 6 months follow the other shape. Fix the document. Flips: the newest files follow the document.

## Run hygiene

19. **The formatter owns formatting.** 20. **A skipped detector is NOT RUN, never zero:** tool absent, rule matched no file, `rg` exit 2, an exclusion that hit an absolute path.

## Contexts and targets

21. **Email needs literals.** 22. **Chart palettes are their own family.** 23. **Brand gradients stay literal.** 24. **Adoption has a target per area, not 100%;** a site with an exact replacement still counts.
25. **A file wholly in the old style** in a module nobody scheduled is residue; a mixed file is a finding. 26. **One reason pasted on more than 5 disables** is a cluster for a person to read.

## Measured

27. **A match in another property family is not exact** (`padding: 13px` is not `--font-size-sm`). Exact means same value in every theme, same family, one candidate.
28. **A generated convention line is a proposal,** one question per rule. Flips: the rule also stands outside the markers, in an ADR or at `error`.
29. **A contested category is a report** even when another document names a side. Flips: a person resolves it.
30. **Layout widths and heights are not drift** unless a size family declares that value.
31. **A text literal is exact only when a key with that value exists in every language.** New copy is the frontend pack's.
32. **A rule's own narrowing is part of it:** `importNames`, `!x` in a group, `allowTypeImports`, an exact path. Read the entry, not its group.
33. **CI that lints through turbo, nx or `pnpm -r` still lints.** Flips: the package has no `lint` script, or a narrower one.
34. **Base equal to HEAD, or a one-day history, is no history:** NOT RUN, never "no growth".
35. **A ceiling in a test is a baseline, and a test that reads the source tree is enforcement.**
36. **`-- see above` is a reason;** read the comment above. Prose that names a directive is not one.

## Do not say

"Obviously the team's style" (which line?) · "close enough" (§ 7) · "I'll fix the formatting too" (§ 19) · "the test needed updating" (then the swap was not exact) ·
"it's legacy" (only by § 16, § 25) · "there's an eslint-disable" (with a reason?).
