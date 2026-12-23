# Proof oracles: documentation, claims against the code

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
- **Container** (V437): `quickstart-verify`'s lane: the image from the repo's pins (`.nvmrc`,
  `engines`, `.python-version`, `go.mod`, `devcontainer.json`), package registries only for install
  steps, `--network none` after, `.env` from `.env.example` only, a time budget per step;
  `blocked (no container runtime)` when no daemon runs.

## Class variants

### V433. Path and symbol resolution (`doc-drift-scan` §1, §2)

- **Proof**: the path resolves under the ladder, or the symbol is defined in the source
- every doc naming the old path or symbol, translations included; a directory and a file form; a package-root-relative form; a `file:line` suffix; the renamed path's new name in every doc; a code comment that cites the doc
- pass: `doc-claims.py --claim=<value>` prints no row (a dated record and a per-module layout name are the control, § 1, § 3)

### V434. Task and flag resolution (`doc-drift-scan` §3, §4, §13)

- `pnpm x`; `pnpm run x`; `pnpm -F pkg x`; `npm run x`; `yarn x`; `bun run x`; `turbo run x`; `make x`; `make -C dir x`; `just x`; `task x`; `poe x`; `tox -e x`; a script run after `cd pkg`; `--flag` and `--flag=value`; `--no-flag`; the env-var equivalent; a CI file that calls the same script
- pass: each form resolves in the manifest or parser the doc runs it against (a third-party CLI flag and a package-local script run from its directory are the control, § 19, § 31)

### V435. Deprecation marker (`doc-drift-scan` §5)

- **Proof**: the symbol or operation the doc presents as current carries no deprecation marker, or the doc says it is deprecated
- JSDoc `@deprecated`; `#[deprecated]`; Go `// Deprecated:`; Java `@Deprecated`; Python `warnings.deprecated` / `DeprecationWarning`; OpenAPI `deprecated: true`
- pass: no doc presents the marked symbol as current (a migration guide naming the old API on purpose is the control)

### V436. Version and tool pins (`doc-drift-scan` §6, §7)

- README, CONTRIBUTING, docs/setup and translations; `.nvmrc`, `engines`, `.tool-versions`, `.python-version`, `requires-python`, `go.mod`, `rust-toolchain`, Dockerfile `FROM`, compose `image:`, the CI matrix, `packageManager`; `npm install` / `npm ci` / `yarn` against `pnpm-lock.yaml`; `pip install -r` against `uv.lock` or `poetry.lock`
- pass: every stated version is admitted by a pin and every install or run command uses the pinned tool (installing the published package with `npm install <name>` is the control)

### V437. Clean-container setup (`quickstart-verify`)

- **Proof**: the setup section, run step by step in a fresh container pinned to the repo's versions, reaches its smoke check
- the full sequence to the smoke check; both platform branches when the doc has them; the pinned runtime; a fresh volume
- pass: every step exits 0 within its budget and the smoke check answers (a step needing a real key is `PREREQUISITE (secret)`, § 21)

### V438. Env claim (`doc-drift-scan` §8, §9, §10)

- every env table; `.env.example` comments; deploy READMEs; translations; required **and** default **and** enum values; a pydantic `env_prefix`; a k6 `__ENV` read
- pass: every documented variable is read, every required one is documented, and every stated default and value set equals the schema's (a platform- or SDK-read variable is the control, § 8)

### V439. Prose endpoint (`doc-drift-scan` §11)

- **Proof**: method and path resolve against the committed spec or the router after prefix normalisation
- method + path + global prefix and version; `{id}` and `:id`; a `curl` to the app's own port; an `http` fence; a table row; every doc naming the old path
- pass: each resolves in the spec or the router (an infra route excluded from the spec and a curl to a third-party port are the control, § 7, § 19)

### V446. Runbook resource (`doc-drift-scan` §14)

- `kubectl -n <ns> <verb> <kind>/<name>`; a CronJob; a compose service; an alert name; a queue name; a resource a KEDA ScaledObject derives (`keda-hpa-<name>`)
- pass: every name resolves in the manifests (a third-party chart's Service and a Secret created out of band are the control, § 19)
