# Proof oracles: DevOps, CI gates

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a docs-only PR) through the real pipeline. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Oracles

- **Seeded failure** (V209, V212): one failing command per gate on a sandbox branch → every required context and every deploy ancestor concludes `failure`, the deploy is `skipped`, the published digest is unchanged (testing's V63, extended to gates that are not tests)
- **Graph assertion** (V213, V214, V228): `ci-graph.py --check=<code>` exits 1 before the fix, 0 after
- **Settings read** (V215, V216, V220, V229): the `gh api` line shows the protection

## Seeded failure, per platform

Put **one** deterministic `exit 1` as the first line of each gate the finding names, on a sandbox branch; push, read the conclusions, revert.

| Platform | Read | Fails first when |
|---|---|---|
| GitHub Actions | `gh run view <id> --json jobs --jq '.jobs[]\|[.name,.conclusion]'`; `gh pr view <n> --json mergeStateStatus`; `crane digest <repo>:<tag>` before and after | the masked job says `success`, the PR is not `BLOCKED`, or the digest moved |
| GitLab CI | `glab api projects/:id/pipelines/:pid/jobs` (`status`, `allow_failure`); the MR's merge status [K?: field name on the installed GitLab] | the job is `failed` with `allow_failure: true` and the pipeline `success`, or the deploy ran |
| CircleCI | job statuses | the step is red and the job green, or a deploy with no `requires:` ran |
| Bitbucket | step results | the step after a masked pipe is green (S5: `set -e`, no pipefail) |
| Azure | task results | a multi-line `script:` whose first line failed ends green (S6 [K?]) |
| Jenkins | build result and stage view | `catchError(buildResult: 'SUCCESS')`, `returnStatus: true` or `propagate: false` turns the stage green |

`act -j <job>` exiting non-zero is a smoke check, never the proof (precedents § 45, § 46).

## Graph assertion (`ci-graph.py`)

`.claude/scripts/ci-graph.py` (fallback `$HOME/.claude/templates/repo-baseline/.claude/scripts/ci-graph.py`) reads GitHub workflows
only: GitLab, CircleCI and Azure rows are grep + read, and say so. Rows print `file:line: CODE key=value…`. Exit 0 is clean, 1 is at
least one row, 2 is NOT-RUN (no YAML loader, a parse error, no workflow, an unreadable settings API).

```bash
python3 .claude/scripts/ci-graph.py --self-test
python3 .claude/scripts/ci-graph.py . --all                                   # every structural check
python3 .claude/scripts/ci-graph.py . --check=deploy-concurrency,deploy-gate,timeout
python3 .claude/scripts/ci-graph.py . --required --online --deploy-ancestors  # needs gh + a token; without --online: NOT-RUN
python3 .claude/scripts/ci-graph.py . --job-of=.github/workflows/ci.yml:42 --shell-of=.github/workflows/ci.yml:42
python3 .claude/scripts/ci-graph.py . --diff-guard="$FIX_BASE" --allow-job=.github/workflows/deploy.yml:deploy-prod
python3 .claude/scripts/ci-graph.py . --diff-guard="$FIX_BASE" --allow-workflow=.github/workflows/ci.yml:concurrency   # a workflow-level finding
```

| Check | Rows |
|---|---|
| `pin-priv` | `PIN×PRIV` (security's class; devops supplies the join) |
| `deploy-concurrency` | `DEPLOY-CANCEL`, `DEPLOY-NOGROUP`, `GROUP-NOT-ENV`, `ENV-SPLIT-GROUPS` |
| `deploy-gate` | `DEPLOY-UNGATED`, `DEPLOY-ALWAYS`, `WORKFLOW_RUN-NO-CONCLUSION` |
| `timeout` | `NO-TIMEOUT`, `WAIT-NO-TIMEOUT` |
| `matrix` | `MATRIX-EXCLUDES-RUNTIME`, `MATRIX-DYNAMIC-UNGUARDED` |
| `cache-keys` | `CACHE-KEY-NO-HASH`, `CACHE-NODE-MODULES`, `CACHE-PREFIX-SKIP-INSTALL` |
| `--required` | `REQUIRED-UNMATCHED`, `REQUIRED-PATH-FILTERED`, `REQUIRED-IF-SKIP`, `REQUIRED-NEEDS-SKIP`, `NO-MERGE-GROUP`, `DUP-NAME`, `AGGREGATOR-WEAK`, `UNREADABLE` |
| `--deploy-ancestors` | one `JOB job= deploys= publishes= env= deploy-via= ancestor-of= required=` row per job |

What counts as a deploy (`deploy-via=`): an `environment:` (`environment`); a deploy or publish verb (`verb`); an action whose name
says deploy, a local `./…/deploy` composite or a hosting action (`action:<name>`), among them `cloudflare/wrangler-action` with its
default command and `pulumi/actions` with `command: up`; a deploy verb in an action's `script:`, `command:` or `args:`
(`action-input:<name>`). `docker/build-push-action` publishes on a non-false `push:` or, with no `push:`, on `outputs: …push=true` or `type=registry`.

**Fails first:** the row prints for the cited job before the fix and is gone after it, with `--diff-guard` clean outside that job.

## Class variants

### V209. Failure swallowed on a non-domain gate: seeded failure (`pipeline-integrity-scan` §1)

- beyond `|| true`: a `continue-on-error` expression that evaluates true; `|| echo`, `; true`; `set +e` never re-enabled; a wrapper script ending in `exit 0` or `trap 'exit 0' ERR`; `make -k`
- GitLab `allow_failure: exit_codes`, and `when: manual`, which allows failure by default (R8); Azure `continueOnError: true`; the Jenkins three above; CircleCI `when: always` on a gate step
- a scanner flag that zeroes the exit: `exit-code: 0`, `--soft-fail`, `--no-fail`, `--no-exit-codes`, zizmor `--format=sarif`, poutine without `--fail-on-violation`
- every gate that is not a test: deploy, publish, image scan, security scanner, smoke, migration check, build, the aggregator, the observability rules gate (test, lint and a11y jobs are testing V63, code-quality and frontend V104)
- pass: the seed turns every required context and every deploy ancestor `failure`; the cleanup step's `|| true` (precedents § 13) stays

### V210. Exit status lost by the shell: shell-semantics probe (§2)

- a pipe under GitHub's default `bash -e` (S1), Bitbucket's `set -e` (S5), Jenkins' `sh -xe` (S7); a multi-line Azure `script:` with no `set -e` (S6 [K?])
- the effective shell comes from step, then job, then workflow `defaults.run.shell` (S2); a `shell: sh` override
- pass: the probe for that platform row exits non-zero on the seeded producer, and the step runs under `set -o pipefail` (`shell: bash` sets it) or checks `PIPESTATUS`

### V211. Required check never reported, or satisfied by a skip: required-check join (§3)

- **Proof**: `ci-graph.py --required --online` + a docs-only PR and a merge-queue entry report real conclusions
- workflow `paths`, `paths-ignore`, `branches` on a required workflow (R3); a job `if:` on actor, label, event or draft (R1); a needs-skip (R2); no `merge_group` with the queue on (R5); a name collision or a renamed job (R6, R7 [K?]); a matrix leg named as the context; a `workflow_dispatch` re-run (R4)
- GitLab `rules:changes` without `compare_to` (R10) plus "skipped pipelines are considered successful"; `needs:optional` (R11); an Azure path-filtered build-validation policy
- pass: a docs-only PR, a bot PR and a merge-queue entry each get a real conclusion on every required context: never Pending for ever, never `skipped` on a context that is not an aggregator

### V212. Deploy or publish not gated on tests: seeded failure + digest unchanged (§4)

- `if: always()`, `!cancelled()` or `success() || failure()` on the deploy **or an ancestor**; a separate `on: push` deploy workflow; `workflow_run` with no `conclusion == 'success'`
- GitLab `needs: []`, `optional: true`, `when: always`; Azure `dependsOn: []`, `condition: always()`; CircleCI no `requires:`; Jenkins `post { always { deploy } }`; a dispatch from any ref
- pass: the seed leaves deploy and publish jobs `skipped`, `crane digest` and `npm view <pkg> versions` unchanged

### V213. Timeouts unset, unbounded waits: graph assertion (§6)

- a job with no `timeout-minutes` (C4: 360 min), except `uses:` callers (precedents § 11); `kubectl rollout status`, `argo rollouts status`, `helm … --wait` with no `--timeout`
- pass: `ci-graph.py --check=timeout` prints nothing; every deploy wait is under `THR-CI-JOB-TIMEOUT`

### V214. Matrix hides signal: graph vs declared runtimes (§7)

- an `exclude:` removing a runtime the project declares (`engines`, `.nvmrc`, `.node-version`, `requires-python`); a dynamic `fromJSON(needs.x.outputs.m)` with no non-empty guard; a required context named after one leg
- pass: `ci-graph.py --check=matrix` prints nothing, and every declared runtime runs on a required leg

### V215. Unvalidated ref built or deployed: settings read + dispatch refusal (§5)

- `ref: ${{ inputs.* }}` or `github.event.inputs.*` into checkout or deploy, whatever the input's name (`version`, `image`); `push: branches: ['**']` on a deploy workflow; a GitLab deploy job with no `$CI_DEFAULT_BRANCH` rule
- pass: the environment's `deployment_branch_policy` (A) restricts the refs, and a dispatch from a feature branch is refused (R)

### V216. Scheduled jobs dead or racing: settings read (§8)

- a `schedule:` on a public repo with no activity (C5: the workflow turns `disabled_inactivity`); two schedules writing one target
- pass: `gh api repos/{o}/{r}/actions/workflows` shows `active` and the last run (`gh run list -w <file> -L 1`) is inside its period
