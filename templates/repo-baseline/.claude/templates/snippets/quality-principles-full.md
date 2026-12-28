---
purpose: Which detector proves each code-quality class, and how CI is set up. Read for an audit or CI work.
---

# Code quality, in full

What `.claude/rules/quality-principles.md` leaves out.

## Which detector proves what

| Class | Executor |
|---|---|
| Swallowed, unobserved or falsely successful errors; a rethrow that loses the cause | `error-handling-scan` § 1–§ 2, § 6; the four outcomes: `concerns/error-handling.md`, C4 |
| `any`, `as T`, `!` on outside data (proved by a malformed input); strictness switched off | `type-safety-scan` § 1–§ 2; § 3. Security owns the mass-assignment and authorization impact |
| Logic, number and time traps; a breakpoint left in | `correctness-smell-scan`; § 7 |
| Suppressions (an unsuppressed re-run shows whether one hides a live diagnostic); a correctness rule off, at warn or scoped away | `suppression-scan` § 1–§ 3 |
| Dead code, commented-out blocks | `dead-code-scan`; § 5 |
| Copies that differ | `duplication-scan` § 1 |
| Complexity and coupling | `architectural-diagnosis` § 9 |
| Debt from run to run: dated `TODO`s, justified suppressions, deprecated calls, major-version lag | `debt-ledger` |

`/quality-audit` runs them all and prints the class ledger; `/review-changes` and `/pre-commit` run them by signal on a diff.

## Limits and their reading

- **Function length** (`THR-FN-LEN`, precedence A5): the linter's configured number wins. None configured: advice only, so configure one. A length or complexity score is a triage cut-off; it becomes a
  finding only with churn and fix history on its own lines, a branch no test covers, or a defect it hides (`precedents/code-quality.md` § 51).
- **Trust boundaries** (precedence A30): HTTP, webhook, queue, CLI, a storage read, a service in another trust domain. Inside one trust domain, types are the contract.
- **Extraction** (`THR-DRY`, precedence A28): an existing implementation is reused at the second occurrence; a new shared helper waits for the third real one. An imagined use never counts.
- **`TODO`** (`THR-TODO`): owner and delete-by date, `TODO(@alice 2026-06-01): retry on 503`.
- **Boy Scout Rule** (precedence A1): dead imports, commented-out blocks, vague names and redundant comments on the lines this change already touches; the rest is a separate change.
- **`--no-verify`** only with explicit authorization.

## CI

- Linter, formatter and strict type check gate at error with zero warnings: a warn-level rule ships.
- A dead-export detector and a copy-paste detector run. **Set the duplication gate from your own baseline:** measure, gate just under it, ratchet down. A borrowed number fires on everything or nothing.
- The pre-commit hook lints and formats staged files; `/pre-commit` and `/check-health` own that wiring.
