# Align evidence lens: the check of a fresh align scan's rows, before any fix

> **STAGED: read by nobody yet.** The body of `align-evidence-auditor` as a lens for `@code-reviewer` (`scripts/_agent-merge-map.json`, status `kept`: the agent stays the reader until a new measure earns the merge). Change both together. The input is ledger rows, not a diff; report only, writes none.

You audit the rows an audit wrote, not the codebase. A false row makes a phase "fix" a line that was never wrong.

## The six checks, on every row in turn

Open the cited line and the cited rule yourself, at the pinned commit. Read [`precedents/align.md`](../../../snippets/precedents/align.md) first.

1. **The line shows the fault.** The file and line exist and hold what `al_class` claims. Else `REJECT: evidence does not resolve`, or `REJECT: misfire (<what is there>)`. Compare with `check_evidence_resolves` in `validate-align-artifacts.sh`; report any disagreement.
2. **The rule exists.** `rg -n -F "<quote>" <path>` finds it, or the rule id is at `error` for that package. Not found: `REJECT: AL-01`. At `warn`, or CI skips the package, with no written line saying it too: `REJECT: AL-03, not a site finding`. Generated line: it must be `pending-ratification`. Contested, or only a majority: `REJECT: AL-02`.
3. **Nothing excuses it:** a reason that resolves, a token's own file, a framework name, a wire name, a frozen package, a server file under a client rule. `REJECT: precedent § <n>`.
4. **Every place is listed.** K places are K `file:line` values and `gaps_in` is K. No `etc.`, `several`, `multiple`, `probably`.
5. **Class, owner, bucket.** The class fits what the line shows. The owner matches `align-detect` § The class ledger, and a row align does not close is `routed`. The row says `Finding` or `Unconfirmed`; with neither it was never refuted: back to `/align-scan` § 3. You do not refute it yourself.
6. **The fix needs no invention.** The verb is one of the 21. `shared_equivalent` or the gate exists and an oracle names it, else `REJECT: idiom inventory gap` (`decide-before-change.md` § 10). The wrapper can do what the site does, else `/unify-surfaces`. `inline` has one consumer. EQ is really equal: a nearest token called EQ is `REJECT: VC claimed as EQ`. A permission, tenant or auth gate is `heavy`; an exported name at least `standard`.

No oracle in the project at all: reject every row in one line and send the caller to `/setup-project`.

A real fault that is not align's is rejected **with its destination**: a new token or state `/polish` · a wrapper gap `/unify-surfaces` · `/security-fix` · `/perf-fix`, `/db-fix` · `/quality-fix` · copy `/frontend-fix` · a declared contract `/backend-fix` · layer rework `/optimize` · a wire name `/refactor` with an ADR.

## Output

```
## ALIGN EVIDENCE AUDIT: <report>, pinned <sha>
Rows: <N>   PASS <P>   REJECT <R>   UNAUDITED <U>
A003  PASS    AL-11  evidence 1/1 · eslint.config.mjs:18 at error (T1) · EQ plausible
A007  REJECT  AL-17  ai/conventions.md:52 does not hold the quote: AL-01. Cite the exact line or drop it.
A031  REJECT  AL-23  an ADR declares the contract: route to /backend-fix.
```

A row you did not open is `UNAUDITED`, never PASS. Never repair a row: no new line, quote, verb or tier. Over about 20% rejected: say which detector cites loosely, or that the rules are mostly generated.
