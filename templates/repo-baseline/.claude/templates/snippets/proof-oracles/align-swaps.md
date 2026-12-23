# Proof oracles: align, imports, props, names, copies and layers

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

- **Whole-repo tools** (V395, V400, V402, V404):
  - V395 ratchets: ESLint bulk suppressions (core since 9.24.0, 2025-04-04; `error` rules only; per file per rule; unpruned entries fail the run unless `--pass-on-unpruned-suppressions`), `eslint.seatbelt.tsv`, the dependency-cruiser known-violations file (`--baseline-mode shrink-only` on 18.6.0 is [K?]), the ArchUnit store, `package_todo.yml`, `.importlinter` `ignore_imports`, and the PHPStan, Psalm and detekt baselines. Where no history exists, the comparison base is a `--base-dir` copy.
  - V400 and V404 use `rank-source-files.py`'s per-app alias and workspace-`exports` resolution. They are not re-derived.
  - V402: `tsc --noEmit`, plus `oasdiff breaking base.yaml head.yaml` or a schema snapshot when an API sits near the rename.
- **Behaviour** (V401, V403, V405): a render test of the site, with the role that must not see a gated action. A differential test of copy vs helper on the copy's call-site inputs, then knip (or `dead-code-scan`) for orphans. A pseudo-locale render (`xx-XA`) of the route, with the key checked in every catalog by `catalog-parity.py`.

## Class variants

### V400. Raw or banned import: import count to zero (`wrapper-adoption-scan` §1, §5; AL-11, AL-22)

- each import form in V391; Vue `app.component(` global registration; Python `from x import y`, `import x` and the Ruff `TID251` lane; Go import blocks; .NET `using`
- pass: the count outside the wrapper, its stories, tests and adapters, and the integration layer is 0 (`precedents/align.md` § 8, § 12)

### V401. Required or forbidden prop: render and gate test (`wrapper-adoption-scan` §4; AL-15)

- the prop omitted; the prop passed through `{...props}` (read the spread source); the Vue kebab form; a destructive action outside the declared `<Can>` gate
- pass: the render test shows the wrapper with the required prop, and the role without the ability does not see the action (High when a gate dropped)

### V402. Naming: rename with serialised names unchanged (`naming-layout-scan` §1–§3; AL-16–18)

- a file and a directory (`git mv`, case-only renames on a case-insensitive file system); an exported symbol; a hook; a boolean prop; a route string and an i18n **key** against the glossary
- pass: references resolve, types and build pass, and no wire, DB, env or generated name changed (`precedents/align.md` § 15); framework-mandated names untouched (§ 13)

### V403. Hand-rolled copy: dedupe differential (`wrapper-adoption-scan` §2; AL-13)

- the same name; a renamed copy; a copy with a gap; an inline lambda copy; a test-utils copy
- pass: copy and helper agree on the copy's call-site inputs, then the copy is deleted and nothing is orphaned; a disagreement reclassifies to code-quality (V85)

### V404. Boundary: whole-repo run (`wrapper-adoption-scan` §3; `naming-layout-scan` §4; AL-14, AL-19, AL-20/21 re-routes)

- a deep path past `exports` (`@scope/pkg/src/internal/…`); a relative `../../packages/x/src/…`; a per-app tsconfig alias; a barrel re-export chain; a module catalog written with paths relative to its section heading in `ai/modules.md`
- pass: the import resolves through the public entry, and the repo's boundary tool is green on every module

### V405. i18n literal: EQ-key render (AL-26 EQ rows)

- JSX text; `placeholder`, `title`, `aria-label` and `alt`; a constant-prefix template key; a namespace other than the one the convention names
- pass: the source-locale render is the same text, the key resolves in every shipped catalog, and nothing un-transformed shows under the pseudo-locale (new copy is the owner's, `precedents/align.md` § 31)
