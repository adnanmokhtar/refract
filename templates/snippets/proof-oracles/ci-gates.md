# Proof oracles: DevOps, CI gates

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a SIGTERM, N replicas starting) through the real pipeline, image or compose file. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Oracles

- **Seeded failure** (V209, V212): One failing command per gate on a sandbox branch → every required context and every deploy ancestor concludes `failure`; the deploy job is `skipped`; the published digest is unchanged (extends testing's V63 CI canary to non-test gates)
- **Graph assertion** (V213, V214, V228): `ci-graph.py --check=<code>` exits 0 on the tree after the fix, 1 before
- **Settings read** (V215, V216, V220, V229): The `gh api` line shows the protection

## Seeded failure, per platform

Seed **one** deterministic failing command in each gate the finding names (`exit 1` as the first
line of the scan, smoke, build or migration-check step; a failing assertion in a test job when
testing's V63 is co-run) on a sandbox branch, push, and read the conclusions. Revert the seed.

| Platform | Read | Fails first when |
|---|---|---|
| GitHub Actions | `gh run view <id> --json jobs --jq '.jobs[]\|[.name,.conclusion]'`; `gh pr view <n> --json mergeStateStatus`; `crane digest <repo>:<tag>` before and after | the masked job concludes `success`, the PR is not `BLOCKED`, or the deploy job ran and the digest moved |
| GitLab CI | `glab ci view` / `glab api projects/:id/pipelines/:pid/jobs` (`status`, `allow_failure`); the MR's merge status [K?: field name on the installed GitLab] | the seeded job is `failed` with `allow_failure: true` and the pipeline `success`, or the deploy job ran |
| CircleCI | the workflow's job statuses from the API or UI | the seeded step is red and the job green, or a `requires:`-less deploy ran |
| Bitbucket | the pipeline's step results | the step after a masked pipe is green (S5: `set -e`, no pipefail) |
| Azure | the run's task results | a multi-line `script:` whose seeded first line failed ends green (S6 [K?]) |
| Jenkins | the build result and the stage view | a `catchError(buildResult: 'SUCCESS')`, `returnStatus: true` or `propagate: false` turns the seeded stage green |

**Green after the fix:** the same seed makes every required context and every deploy ancestor
conclude `failure`, the deploy is `skipped`, and the digest (`crane digest`) or published version
(`npm view <pkg> versions`) is unchanged. Locally, `act -j <job>` exiting non-zero is a smoke check,
never the proof (precedents § 45, § 46).

## Graph assertion (`ci-graph.py`)

`ci-graph.py` ships in the repo baseline (`.claude/scripts/ci-graph.py`; fallback
`$HOME/.claude/templates/repo-baseline/.claude/scripts/ci-graph.py`). It parses
`.github/workflows/*.y{a,}ml` with PyYAML, else Ruby psych, else `uv run --with pyyaml`, and exits 2
(`NOT-RUN (no YAML loader)`) when none is present. Rows print as `file:line: CODE key=value…`;
exit 0 is clean, 1 is at least one finding row, 2 is NOT-RUN (no loader, a parse error, no
workflow found, an unreadable settings API).

```bash
python3 .claude/scripts/ci-graph.py --self-test
python3 .claude/scripts/ci-graph.py . --all                                   # every structural check
python3 .claude/scripts/ci-graph.py . --check=deploy-concurrency,deploy-gate,timeout
python3 .claude/scripts/ci-graph.py . --required --online --deploy-ancestors  # needs gh + a token; without --online: NOT-RUN
python3 .claude/scripts/ci-graph.py . --job-of=.github/workflows/ci.yml:42 --shell-of=.github/workflows/ci.yml:42
python3 .claude/scripts/ci-graph.py . --diff-guard="$FIX_BASE" --allow-job=.github/workflows/deploy.yml:deploy-prod
python3 .claude/scripts/ci-graph.py . --diff-guard="$FIX_BASE" --allow-workflow=.github/workflows/ci.yml:concurrency   # a workflow-level finding
```

The rows, by check: `pin-priv` → `PIN×PRIV` (security's class; devops supplies the join) ·
`deploy-concurrency` → `DEPLOY-CANCEL`, `DEPLOY-NOGROUP`, `GROUP-NOT-ENV`, `ENV-SPLIT-GROUPS` ·
`deploy-gate` → `DEPLOY-UNGATED`, `DEPLOY-ALWAYS`, `WORKFLOW_RUN-NO-CONCLUSION` · `timeout` →
`NO-TIMEOUT`, `WAIT-NO-TIMEOUT` · `matrix` → `MATRIX-EXCLUDES-RUNTIME`, `MATRIX-DYNAMIC-UNGUARDED` ·
`cache-keys` → `CACHE-KEY-NO-HASH`, `CACHE-NODE-MODULES`, `CACHE-PREFIX-SKIP-INSTALL` ·
`--required` → `REQUIRED-UNMATCHED`, `REQUIRED-PATH-FILTERED`, `REQUIRED-IF-SKIP`,
`REQUIRED-NEEDS-SKIP`, `NO-MERGE-GROUP`, `DUP-NAME`, `AGGREGATOR-WEAK`, `UNREADABLE` ·
`--deploy-ancestors` → one `JOB job= deploys= publishes= env= deploy-via= ancestor-of= required=` row
per job. A job deploys when it has an `environment:` (`deploy-via=environment`), runs a deploy or
publish verb (`verb`), uses a deploy action: any action whose name says deploy, a local
`./…/deploy` composite, or a hosting action such as `appleboy/ssh-action`, `pulumi/actions` with
`command: up`, `cloudflare/wrangler-action` with its default command (`action:<name>`): or passes a
deploy verb in an action's `script:` / `command:` / `args:` input (`action-input:<name>`). A
`docker/build-push-action` publishes on a non-false `push:` or, with no `push:` input, on
`outputs: …push=true` / `type=registry`.
**Fails first:** the row prints for the cited job before the fix and is gone after it, with
`--diff-guard` clean outside the finding's job. GitLab, CircleCI and Azure are not modelled yet:
their rows are grep + read, and say so.

## Class variants

### V209. Failure swallowed on a non-domain gate: seeded failure (`pipeline-integrity-scan` §1)

- `continue-on-error: true` on a job or a step, and an expression that evaluates true; `|| true`, `|| :`, `|| exit 0`, `|| echo`, `; true` at the end; `set +e` never re-enabled; a wrapper script ending in `exit 0` or `trap 'exit 0' ERR`; `make -k`
- GitLab `allow_failure: true` / `allow_failure: exit_codes` and the `when: manual` default (R8); Azure `continueOnError: true`; Jenkins `catchError(buildResult: 'SUCCESS')`, unchecked `returnStatus: true`, `propagate: false`; CircleCI `when: always` on a gate step
- scanner flags that zero the exit: `exit-code: 0`, `--exit-code 0`, `--soft-fail`, `--no-fail`, `--no-exit-codes`, zizmor `--format=sarif`, poutine without `--fail-on-violation`
- every non-domain gate: deploy, publish, image scan, security scanner, smoke, migration check, build, the aggregator, the observability rules-gate job (test, lint and a11y jobs are testing V63, code-quality and frontend V104)
- pass: the seeded failure turns every required context and every deploy ancestor `failure`; the cleanup step's `|| true` (precedents § 13) stays

### V210. Exit status lost by the shell: shell-semantics probe (§2)

- a pipe into `tee`, `grep`, `head`, `tail`, `sed`, `awk`, `jq`, `sort`, `uniq`, `cut` or `xargs` under GitHub's default `bash -e` (S1), Bitbucket's `set -e` (S5), Jenkins' `sh -xe` (S7); a multi-line Azure `script:` with no `set -e` (S6 [K?])
- the effective shell from step, job and workflow `defaults.run.shell` (S2); a `shell: sh` override
- pass: the probe for that platform row exits non-zero on the seeded producer, and the step runs under `set -o pipefail` (or `shell: bash`, or a `PIPESTATUS` check)

### V211. Required check never reported, or satisfied by a skip: required-check join (§3)

- **Proof**: `ci-graph.py --required --online` + a docs-only PR and a merge-queue entry report real conclusions
- workflow `paths`, `paths-ignore`, `branches` on a required workflow (R3); a job `if:` on actor, label, event or draft (R1); a needs-skip (R2); no `merge_group` with the queue on (R5); a name collision or a renamed job (R6, R7 [K?]); a matrix leg named as the context; a `workflow_dispatch` re-run (R4)
- GitLab `rules:changes` without `compare_to` (R10) plus "skipped pipelines are considered successful"; `needs:optional` (R11); an Azure path-filtered build-validation policy
- pass: a docs-only PR, a bot PR and a merge-queue entry each get a conclusion from a real run on every required context: never Pending-forever, never `skipped` on a non-aggregator context

### V212. Deploy or publish not gated on tests: seeded failure + digest unchanged (§4)

- a missing `needs:` chain; `if: always()`, `!cancelled()`, `success() || failure()` on the deploy or an ancestor; a separate `on: push` deploy workflow; `workflow_run` with no `conclusion == 'success'` check
- GitLab `needs: []`, `optional: true`, `when: always`; Azure `dependsOn: []`, `condition: always()`; CircleCI no `requires:`; Jenkins `post { always { deploy } }`; a dispatch from any ref
- pass: the seeded failure leaves the deploy and publish jobs `skipped`, `crane digest` and `npm view <pkg> versions` unchanged

### V213. Timeouts unset, unbounded waits: graph assertion (§6)

- every job with no `timeout-minutes` (C4: 360 min), except `uses:` callers (precedents § 11); `kubectl rollout status`, `argo rollouts status`, `helm … --wait` with no `--timeout`
- pass: `ci-graph.py --check=timeout` prints nothing; every deploy wait carries a bound under `THR-CI-JOB-TIMEOUT`

### V214. Matrix hides signal: graph vs declared runtimes (§7)

- an `exclude:` that removes a runtime the project declares (`engines`, `.nvmrc`, `.node-version`, `requires-python`); a dynamic `fromJSON(needs.x.outputs.m)` with no non-empty guard; a required context named after one leg
- pass: `ci-graph.py --check=matrix` prints nothing, and every declared runtime runs on a required leg

### V215. Unvalidated ref built or deployed: settings read + dispatch refusal (§5)

- `ref: ${{ inputs.* }}` / `github.event.inputs.*` into checkout or deploy; free-text dispatch inputs named `ref`, `branch`, `sha`, `tag`, `version`, `image`; `push: branches: ['**']` on a deploy workflow; GitLab deploy jobs with no `$CI_DEFAULT_BRANCH` rule
- pass: the environment's `deployment_branch_policy` (A) restricts the refs, and a dispatch from a feature branch is refused (R)

### V216. Scheduled jobs dead or racing: settings read (§8)

- a `schedule:` on a public repo with no activity (C5); a workflow in `disabled_inactivity`; two schedules writing one target
- pass: `gh api repos/{o}/{r}/actions/workflows` shows `active` and the last run (`gh run list -w <file> -L 1`) is inside its period
