# Proof oracles: DevOps, CI caches, affected runs and speed

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a SIGTERM, N replicas starting) through the real pipeline, image or compose file. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Class variants

### V217. Cache key wrong or stale; Docker layer cache misuse: cache probe (`pipeline-cache-scan` §1, §2)

- `actions/cache` keys without `hashFiles(`; `node_modules` cached; `restore-keys` with an install skipped on a prefix hit; no `runner.arch` on mixed runners; setup-* `cache:`; GitLab `cache:key` without `files:`; CircleCI `restore_cache` without `{{ checksum`
- buildx `type=gha` without `mode=max`, several images without `scope=`, a release build reading a PR-populated scope (the poisoning half is security's)
- pass: a lockfile change misses the exact key and reinstalls; with the cache deleted the build is still green

### V218. Affected detection broken: affected probe (§3)

- **Proof**: One-package PR → only it; shared-lib PR → its dependents
- `nx affected`, `turbo --filter=…[`, `--affected`, `git diff … origin/` joined with a shallow `fetch-depth` (default 1); PR workflows with no concurrency (superseded runs)
- pass: a PR touching one package runs only it; a PR touching a shared library runs its dependents; the empty set never skips a required test

### V219. Slow structure: run timing (§4)

- serial `needs:` chains with no data dependency; no sharding; queue time per job
- pass: p50/p95 per workflow from `gh api …/actions/runs?per_page=100`, labelled measured, against the project's declared budget (no default threshold; L, report-only)
