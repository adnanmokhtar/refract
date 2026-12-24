# CI platform semantics: the facts every pipeline verdict rests on

A pipeline verdict that depends on how a platform runs a step names the row it rests on (`S1`, `C7`); one that names none is
invalid. No tag: read in the platform's docs on 2026-10-10. `[K]`: known, not re-read. `[K?]`: uncertain, so prove it with one
job or a local shell before you assert it. Settled verdicts: [`precedents/devops.md`](precedents/devops.md); proofs:
[`proof-oracles.md`](proof-oracles.md) § DevOps.

## Shells and exit status

- **S1** GitHub Actions: `run:` with no `shell:` on Linux/macOS runs `bash -e {0}`: errexit, **no pipefail**. An explicit `shell: bash` runs `bash --noprofile --norc -eo pipefail {0}`. With no bash on the runner, the default is `sh -e {0}`.
- **S2** GitHub Actions: Effective shell order: step `shell:` → job `defaults.run.shell` → workflow `defaults.run.shell` → the S1 default (`ci-graph.py --shell-of`).
- **S3** GitLab CI: The bash executor runs the script with `set -eo pipefail`; `FF_ENABLE_BASH_EXIT_CODE_CHECK` (default off) adds a per-line check with known false aborts in `else` branches. `[K?]`
- **S4** CircleCI: Default shell `/bin/bash -eo pipefail` (or `/bin/sh -eo pipefail`); each step is a fresh shell.
- **S5** Bitbucket Pipelines: Each build starts with `set -e`, **no pipefail**.
- **S6** Azure Pipelines: A multi-line `script:` on Linux has **no errexit**: only the last command's exit code decides the step. `[K?]`
- **S7** Jenkins: An `sh` step runs `sh -xe` unless the script has a shebang; no pipefail. `[K]`

Probe (V210): `bash -e -c 'false | tee /dev/null'` → 0; `bash -eo pipefail -c 'false | tee /dev/null'` → 1;
`bash -c $'false\necho done'` → 0; `sh -e -c 'false | cat'` → 0.

## Skips, required checks and failure tolerance

- **R1** GitHub Actions: A job skipped by its own `if:` reports **success**.
- **R2** GitHub Actions: A job whose `needs:` dependency failed or was skipped is skipped and does **not** report failure, unless its `if:` uses a status function (`always()`, `!cancelled()`); an aggregator needs `if: always()` plus an explicit check of `needs.*.result`.
- **R3** GitHub Actions: A workflow skipped by `paths`, `paths-ignore`, `branches` or a commit-message skip leaves its checks **Pending**: the PR waits ("Waiting for status to be reported"). Path filters are not evaluated on tag pushes; `branches` and `paths` must both match.
- **R4** GitHub Actions: Passing states for a required check: `success`, `skipped`, `neutral`; it must pass on the latest SHA; a check can be picked as required only if it ran in the repository in the last 7 days; a `workflow_dispatch` run on the head branch does **not** satisfy it.
- **R5** GitHub Actions: With the merge queue on, a required-check workflow needs `on: merge_group` beside `pull_request`, or the check is never reported and the merge fails.
- **R6** GitHub Actions: A check run and a commit status with the same required name must **both** pass.
- **R7** GitHub Actions: Two workflows emitting one job name for one required context: which run the rule matches. `[K?]`
- **R8** GitLab CI: `allow_failure` defaults to **true** only for `when: manual` jobs (false for `rules: … when: manual`); `allow_failure: exit_codes` narrows it.
- **R9** GitLab CI: `retry` is 0–2 and `retry:when` defaults to `always`, which retries real script failures.
- **R10** GitLab CI: `rules:changes` evaluates **true** on new-branch pipelines and on pipelines with no push event (tag, schedule, manual) unless `compare_to:` is set.
- **R11** GitLab CI: `needs:optional: true` with the needed job absent starts the job immediately, like `needs: []`.

## Concurrency, environments, timeouts, schedules, caches

- **C1** GitHub Actions: `concurrency`: at most one running and one pending run per group; a new pending run replaces the old pending one (`queue: single`, the default); `cancel-in-progress: true` also cancels the **running** one; `queue: max` keeps up to 100 pending FIFO and is invalid with `cancel-in-progress`.
- **C2** GitLab CI: `resource_group` is the deploy mutex (default process mode `unordered`; `oldest_first` / `newest_first` via the API [K]); `interruptible` defaults to false; `workflow:auto_cancel:on_new_commit` is `conservative` / `interruptible` / `none`.
- **C3** GitHub Actions: An environment's protection rules all pass before the job reaches a runner; environment secrets are unavailable until a reviewer approves; `deployment: false` skips the deployment object and cannot be combined with custom protection rules.
- **C4** GitHub Actions: `jobs.<id>.timeout-minutes` defaults to **360**; a step timeout has no default (max 360). `THR-CI-JOB-TIMEOUT`.
- **C5** GitHub Actions: Scheduled workflows are disabled after **60 days** with no repository activity (public repos) and are disabled by default on public forks.
- **C6** GitHub Actions: A cache restores from its own branch, the default branch and the PR base branch; PR caches are scoped to `refs/pull/N/merge`; tags are isolated; keys are immutable; 7-day idle eviction; 10 GB default (raisable, billed above); entries are unsigned, and anyone with read access can open a PR and read cache contents.
- **C7** GitHub Actions: `actions/cache` sets `cache-hit` to `'true'` only on an exact key match; a `restore-keys` prefix hit is not `'true'`, so an install guarded by anything but `cache-hit != 'true'` is skipped on a partial restore (the README disagrees with itself on the non-exact value: compare to `'true'` only).
- **C8** GitHub Actions: `actions/setup-node` with `cache:` builds its own key from the OS, the arch, the package manager and the lockfile hash; `actions/setup-python` adds the Python version. Their caches hold the download cache, not `node_modules` / the venv.
- **C9** GitLab CI: Protected and unprotected pipelines get separate caches by default (`-protected` / `-non_protected` key suffix; a project setting turns the split off, `cache:unprotect: true` shares one job's cache); `cache:fallback_keys` (up to 5) are tried in order, then `CACHE_FALLBACK_KEY`; caching is best-effort, never a guarantee.
- **C10** CircleCI: A cache key is immutable and the **first write wins**: a later `save_cache` to the same key is discarded silently; each `restore_cache` key is a prefix and the most recent match wins; `{{ epoch }}` is a new key every run; caches are retained 15 days.
- **C11** BuildKit (any CI): `cache-to` `mode=min` (the default) exports the final stage's layers only, so builder stages re-run; `mode=max` exports every stage; `inline` supports `min` only; `type=gha` `scope` defaults to `buildkit`, so every build sharing it overwrites the others; `type=gha` needs Buildx ≥ 0.21.0 and BuildKit ≥ 0.20.0 since the 2025-04-15 cache service change.

## Dated changes that flip verdicts (gate 3)

- **2025-04-15** GitHub: buildx `type=gha` needs Buildx ≥ 0.21.0 and BuildKit ≥ 0.20.0 (C11).
- **2025-10-28** GitHub: immutable releases (`.immutable` on a release).
- **2025-12-08** GitHub: `pull_request_target` always runs the default-branch workflow.
- **2026-06-18** GitHub: `actions/checkout` v7.0.0 refuses a fork-PR checkout under `pull_request_target` / `workflow_run`
  unless `allow-unsafe-pr-checkout: true`; **2026-07-20** backported to v2.8.0, v3.7.0, v4.4.0, v5.1.0 and v6.1.0.
- **2026-11-02** GitHub: the default rule that disables `pull_request_target` on public repos is enforced.
- Helm 4 renames `--atomic` to `--rollback-on-failure` and changes `--wait` `[K?]`: read `helm upgrade --help` on the
  installed major.
