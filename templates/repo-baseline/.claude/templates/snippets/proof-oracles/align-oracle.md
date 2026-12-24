# Proof oracles: align, the convention and its rules

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Every fix row carries a **proof class**. **EQ**: the value is equal in every theme, within one property family, with one candidate; proven by a zero diff (V394, V396). **VC**, a visible change: proven only by an approved visual diff (V407). **FN**, a verb that adds a declared idiom: proven by a behaviour test (V401). An LLM judge may move a PASS to `pending-review`, never a FAIL to PASS.

- Run project-local binaries only, never `npx -y`; no `--cache`; Playwright writes to `--output=$RUN/pw`. A missing binary is `blocked (<tool> not installed)`; `rg` exit 2 is `blocked (rg exit 2)`.
- Never Omlet or Chromatic: their data leaves the machine.
- On ESLint 10 or later only flat config counts.
- Where a rule can say it, write the rule first with BAD and GOOD tests, run it on 5 to 10% of the sites, read every diff, then sweep.
- An align commit edits no test, snapshot, fixture or class lint config (V408).
- Before and after run on the same machine, fonts ready, transitions off.

Settled questions: [`../precedents/align.md`](../precedents/align.md).

## Harnesses

- **Quote and config** (V389, V390, V406):
  - `rg -n -F -- "<quote>" <oracle file>` must return ≥ 1. A quote with no hit drops the row and counts it as `AL-01: k dropped`.
  - For a config oracle, run the project's own ESLint as `eslint --print-config <one file per package>`, compared with `oracle-map.py`'s static parse; a mismatch prints `static≠resolved`. How `--print-config` behaves on an ignored file is [K?].
  - V390 runs the rule at `error` from a scratch flat config under `$RUN`. An ESLint 10 config outside the repo resolving the repo's plugins by bare name is [K?]; the build settles it (for example with `createRequire(<repo>/package.json)`).
- **Sweep gate** (V391–V393, V398, V399, V408): `align-sweep-gate.py <oracle|approval|diffkind|lock-paths|scope|redetect|consistency|names|roundtrip|ratchet|lock-count|vacuous> --repo=. --base=<ref> --ledger=<md>` reads the ledger (the indented `- id:` form), `git diff -U0 <base>` and the run folder. It prints a TSV verdict per row and per run, exits 1 on any FAIL and 4 on NOT RUN or pending-review, and never writes into the repo.
  - `diffkind` rejects whitespace-only files (`git diff -w --ignore-blank-lines` empty) and AST-unchanged files (`difft --exit-code` when installed; its exit codes on 0.71 are [K?]; else a token-stream compare).
  - `names` uses `token-map.py --names`, package `exports` and the wrapper's prop types. For CSS, `stylelint-value-no-unknown-custom-properties` with `importFrom` the token file is the deterministic check when installed.
  - `vacuous` reads `matched N files` lines, or plants a canary in `mktemp -d` under `$TMPDIR`. dependency-cruiser and eslint-plugin-boundaries pass silently on patterns that match nothing.
- **Whole-repo tools** (V395, V400, V402, V404):
  - V395 ratchets: ESLint bulk suppressions (core since 9.24.0, 2025-04-04; `error` rules only; per file per rule; unpruned entries fail the run unless `--pass-on-unpruned-suppressions`), `eslint.seatbelt.tsv`, the dependency-cruiser known-violations file (`--baseline-mode shrink-only` on 18.6.0 is [K?]), the ArchUnit store, `package_todo.yml`, `.importlinter` `ignore_imports`, and the PHPStan, Psalm and detekt baselines. Where no history exists, the comparison base is a `--base-dir` copy.
  - V400 and V404 use `rank-source-files.py`'s per-app alias and workspace-`exports` resolution. They are not re-derived.
  - V402: `tsc --noEmit`, plus `oasdiff breaking base.yaml head.yaml` or a schema snapshot when an API sits near the rename.

## Class variants

### V389. Invented convention: oracle quote resolves (`convention-oracle` §1, AL-01)

- a row citing a doc line that does not exist; a quote paraphrased instead of copied; a rule id at `warn` cited as enforced; a quote found only inside `refine-enriched` markers (T2g, not T2); a rule from another package's config
- pass: every kept row's quote is found verbatim in its cited file, or its rule id is at `error` for that file; every other row is dropped and counted (a config-only rule with no prose is the control, `precedents/align.md` § 2)

### V390. Declared but unenforced: rule at error count (`convention-oracle` §3, AL-03; `convention-ratchet-scan` §3, AL-31)

- the rule absent, `off`, or at `warn`; a package missing from every CI lint job (read with `rg --hidden`); a package config that does not spread the shared config; `extend-ignore` of a banned-api code; a stale `.eslintrc*` beside a flat config on ESLint ≥ 10
- pass: the rule is at `error` over the declared scope and CI lints it; the scratch count at `error` is recorded (a semantic rule no tool can express is the control: it is marked agent-checked, not unenforced)

### V395. Ratchet regression: shrink-only (`convention-ratchet-scan` §2, §4; AL-30, AL-32)

- a count per (file, rule) that rose; a new known-violation entry; an `ignore_imports` line added; a rule downgraded in a static-parse diff; old-shape sites in files added after the migration ADR's date (counted double)
- pass: every count at head ≤ base and no rule loosened (a rebaseline in the same commit as a boundaries v7 or unicorn v65 bump, with an ADR line, is the control)

### V398. Hallucinated name: emitted names

- a token that is not in the token source (`var(--color-dangerous)`); an import subpath not in `exports`; a prop the wrapper's types do not declare; a hook name not exported
- pass: every name the diff introduced exists in the declared set

### V399. Vacuous rule: non-vacuous

- a boundaries element pattern that matches 0 files (`src/featurez/*`); an `.ls-lint.yml` directory key that loosens its subtree; a stylelint `ignoreFiles` glob that covers the scope
- pass: the rule matched N > 0 files, or the canary turned it red; otherwise the class is `NOT RUN`, not clean

### V406. Suppression: reason resolves (`convention-ratchet-scan` §1; AL-29)

- a line, next-line, block and file-level disable of a convention rule; `# noqa: TID251`; `// nolint`; `ast-grep-ignore`; the same reason on more than 5 disables of one rule
- pass: the ADR or ticket id resolves, or the disable is removed and the site fixed; a reasonless or boilerplate cluster stays a row (`precedents/align.md` § 3, § 26)
