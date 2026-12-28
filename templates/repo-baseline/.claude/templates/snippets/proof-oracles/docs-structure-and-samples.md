# Proof oracles: documentation, links, samples and structure

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Each class is a fact with two ends (the doc line and the code line) or an execution. Family **S** is a static fact, **T** a tool exit, **X** an execution in a scratch copy, **M** a planted defect that must turn the gate red.

- Work in `git archive HEAD | tar -x -C "$TMPDIR/…"`. External links run only under `--network`.
- Read each tool's own exit codes (`../precedents/documentation.md` § 32): lychee exits 2 on broken links and 1 on its own error. A gate that cannot fail (`remark` without `--frail`, `oasdiff breaking` without `--fail-on ERR`, `onBrokenAnchors: warn`) proves nothing until V432 turns it red.
- pytest exit 5, doctest over fences with no `>>>`, Spectral with no ruleset: `blocked`.
- After the fix `doc-claims.py --claim=<value>` prints no row in any doc, translations included.
- A generated doc is fixed at its source, never by hand.

Settled questions: [`../precedents/documentation.md`](../precedents/documentation.md).

## Harnesses

- **Recheck** (every S variant): `python3 -I .claude/skills/doc-drift-scan/scripts/doc-claims.py
  <repo> --recheck=<row-id>` exits 1 while the candidate exists and 0 once it is gone (2 when a lane
  is blocked); `--claim=<value>` lists every doc still naming the value; `--class=<id>` re-runs one
  class. The engine's `--self-test` covers each lane's seed and decoy.
- **Link checker** (V430, V431): `lychee --offline --include-fragments --no-progress --format json
  './**/*.md'` (exit 2 = broken links, 1 = lychee failed); with a site renderer, its strict build in
  a scratch copy (`mkdocs build --strict` with `validation.links.anchors: warn`, `sphinx-build -W
  --keep-going -b dummy`, `docusaurus build` with `onBrokenAnchors: 'throw'`). V431 runs online with
  `GITHUB_TOKEN`, `--accept 200..=299,403,429` and a second run; `--cache` only from a scratch copy,
  because lychee writes `.lycheecache` into the working directory.
- **Mutation** (V432): copy the docs and the gate config to `$TMPDIR`, plant one link to a missing
  file and one link to a missing anchor (for DC-4: one example that does not compile), run the gate
  command CI runs, assert a non-zero exit with the gate's own exit map, delete the copy.
- **Fence lanes** (V441, V442): `doc-claims.py <repo> --fences=$TMPDIR/fences` writes each fence and
  `fences.tsv` (kind `candidate`, `doctest`, `fragment`, `excerpt`, `shell`, …). TS: a scratch
  `tsconfig` that `extends` the package's own, `tsc --noEmit --incremental false`. Python: `python3
  -I -m py_compile`, then the import in the project venv. Doctest: `python -m pytest
  --doctest-glob='*.md' -p no:cacheprovider` in a scratch copy (exit 5 = NOT-RUN). Rust: `cargo test
  --doc`. Go: `go vet` and `go test -run Example`.
- **Spec tools** (V440): `REDOCLY_TELEMETRY=off redocly lint` with `no-invalid-media-type-examples`
  and `no-invalid-schema-examples`, or Spectral with `oas3-valid-media-example` and
  `oas3-valid-schema-example` from an explicit ruleset; the engine's `specex` lane validates JSON
  specs without either tool.
- **Release notes** (V445): `git log --format='%h %s%n%b' <last-tag>..HEAD` filtered to `!:` and
  `BREAKING CHANGE:`, each matched in the section that covers it; `kacl-cli verify --json` (exit =
  error count) or the engine's `changelog` lane; for a spec, `oasdiff breaking --fail-on ERR
  <tag>:openapi.json HEAD:openapi.json`.

## Class variants

### V430. Link and anchor resolution (`doc-structure-scan` §1, §2, §5)

- **Proof**: every relative link resolves to a file, and every fragment to a heading slug of the renderer in use; every link into the docs from code, alerts or config resolves
- the same target linked from every doc; reference-style definitions; images; HTML `href` / `src`; the translated copies; site-root links (`/docs/x`) under the renderer's root; duplicate headings (`-1` on GitHub, `_1` on MkDocs); headings with code, emoji or punctuation; non-Latin headings; custom ids (`{#id}`); inbound links from code strings, alert `runbook_url` and package `homepage`
- pass: lychee offline with fragments exits 0, and `doc-claims.py --class=DL-1,DL-2,DK-3` prints no row for the target (a `#L42` line anchor and a gitignored output are the control, `precedents/documentation.md` § 4, § 10)

### V431. External link (`doc-structure-scan` §3)

- **Proof**: the URL answers 2xx twice, with a token for GitHub; 403, 429 and 999 are not dead
- 404; 410; DNS failure; a redirect chain to a 404; a GitHub URL behind rate limits
- pass: two runs with a token answer 2xx or an accepted code (403 behind an auth wall, 429 and 999 are the control, § 15)

### V432. Gate mutation (`doc-structure-scan` §4; `doc-sample-scan` §4)

- a broken relative link; a broken anchor; a broken nav entry; a broken example fence; the gate on the PR workflow, not only on `main`; a matrix job that skips docs
- pass: each planted defect exits non-zero through the gate's own exit map (lychee 2, markdownlint-cli2 1, `remark --frail` 1, `mkdocs build --strict` non-zero); the unplanted copy exits 0

### V440. Spec example validation (`doc-sample-scan` §5)

- **Proof**: every `example` and `examples` value validates against its schema, and none is a placeholder
- request and response examples; `components.examples`; `examples` maps; nested objects; enum values; required keys
- pass: the example rules exit 0 and no example is a placeholder (`"string"`, `0`, `"example"`) (an `externalValue` example is the control)

### V441. Fence compile (`doc-sample-scan` §1)

- every fence of the same API across docs; the README the registry renders; docstring examples; a removed export; an old arity
- pass: every candidate fence compiles in the scratch config (an excerpt with `// ...` is the control, § 14)

### V442. Doctest output (`doc-sample-scan` §2)

- **Proof**: every `>>>`, `// Output:` or doctest block prints what the doc states
- `>>>` blocks in Markdown and docstrings; Go `// Output:`; rustdoc; Elixir `iex>`
- pass: the stated output equals the printed one under the project's runner (non-deterministic output patched or marked is the control)

### V443. Embedded snippet sync (`doc-sample-scan` §3)

- embedme `// path#L10-L20`; `file=` imports; `--8<--` snippets; `!!raw-loader`; Sphinx `literalinclude` with `:lines:`
- pass: the committed snippet equals its source region and every embedded path and range exists

### V444. Docstring rule and ratchet (`docstring-coverage`)

- the whole public surface of the package (`exports`, `__all__`, `pub`); `@param` names and order; returns; `@throws` against real throws; intra-doc links
- pass: the tool rule exits 0 and coverage ≥ the recorded baseline (an unpublished app's internal symbol is advisory, § 23)

### V445. Release notes (`doc-drift-scan` §12; `doc-structure-scan` §9)

- each `!:` and `BREAKING CHANGE:` commit since the last tag, in every changelog that covers it (root and per-package); a removed CLI flag; a removed export; `oasdiff breaking` between tags; version order; duplicate versions; ISO dates; compare links; `[Unreleased]` first
- pass: every breaking item appears in its section and the changelog parses (an unreleased commit under a generator is the control, § 17; an omission is retro-fixable, § 25)

### V447. ADR graph (`doc-structure-scan` §6, §7, §8)

- both ends of every supersession; the index table; the status vocabulary from the project's template; duplicate numbers; title number ≠ file number; a date mistaken for an id
- pass: the graph is reciprocal, every status is in the vocabulary and agrees with the index, every number is unique (a partial supersession is the control, § 30)

### V448. Translation parity and freshness (`doc-structure-scan` §10, §11, §12)

- every declared locale (Docusaurus `i18n.locales`, mkdocs-static-i18n languages, `docs/<lc>/`, `README.<lc>.md`); fenced commands; inline commands; link targets; the source-commit marker
- pass: every page exists per declared locale, code and links equal the source's, and the marker is current (a page with an outdated banner under a declared lag policy is the control, § 11)

### V449. Hygiene, nav and diagram (`doc-structure-scan` §13, §14; `doc-drift-scan` §15)

- `TBD`, `TODO`, `FIXME`, `lorem ipsum`, `<insert …>` in prose; MkDocs `nav` and `not_in_nav`; Docusaurus `sidebars.*`; mdBook `SUMMARY.md`; Sphinx toctree; a diagram box naming a deleted module
- pass: no placeholder outside fences, every nav entry resolves, every page is in the nav or linked, every diagram box resolves (a placeholder in a config fence is the control, § 6)
