# Proof oracles: DevOps, migrations, deploys, canaries

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a SIGTERM, N replicas starting) through the real pipeline, image or compose file. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Oracles

- **Graph assertion** (V213, V214, V228): `ci-graph.py --check=<code>` exits 0 on the tree after the fix, 1 before
- **Settings read** (V215, V216, V220, V229): The `gh api` line shows the protection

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

### V227. Migration topology: scale cold start (`deploy-safety-scan` §1)

- migrate in the entrypoint, CMD or `main.ts` boot (`getMigrator().up()`, `migrationsRun: true`); an initContainer; Spring Flyway/Liquibase auto-run; a Helm hook with no `hook-delete-policy`; migrate after the deploy verb; the lock disabled (`PRISMA_SCHEMA_DISABLE_ADVISORY_LOCK`); a lockless runner (Django, Alembic, TypeORM; MikroORM measured lockless: 6.6.16 on 2026-10-10, three concurrent `getMigrator().up()` applied a data migration 3 times, applied a DDL migration once with 2 boots exiting 1, and on a first-ever run 2 of 3 failed creating the migrations table itself); `--rollback-on-failure` / `--atomic` over a contract migration
- pass: `docker compose up --scale app=3` from an empty database writes exactly one row per migration with 0 crash-loops, and a kill mid-run is recovered by the next start

### V228. Deploy concurrency: graph assertion + two-push race (§2)

- `cancel-in-progress: true` at workflow or job scope covering a deploy; a deploy with no group; a group keyed on the ref, not the environment; two workflows deploying one environment under different groups; GitLab `interruptible: true` on deploy or no `resource_group` (C2); Jenkins with no `disableConcurrentBuilds()` / `lock(`
- pass: `ci-graph.py --check=deploy-concurrency` prints nothing; two pushes 10 s apart in a sandbox repo → the first deploy completes, the final SHA is the latest, no `pending-upgrade` or Terraform lock is left (L); the PR workflow still cancels superseded runs (the control)

### V229. Environment unprotected: settings read + dispatch refusal (§3)

- a deploy job with no `environment:`; an environment with no required reviewers, no branch policy, or `can_admins_bypass` on prod
- pass: `gh api repos/{o}/{r}/environments` shows reviewers and a branch policy on prod, and a dispatch from a feature branch is refused

### V230. Rollout not gated: rollout red (§4)

- a deploy verb with no `rollout status`, `--wait`, `services-stable`, `argocd app wait` or `argo rollouts status` in the same job; a smoke test with no version assertion (`curl …/version | grep "$SHA"`)
- pass: deploying a crash-looping image to a throwaway cluster turns the pipeline red inside the timeout (isolated kubeconfig)

### V232. Canary without a real gate: canary checks (`progressive-delivery` §5)

- a `successCondition` / `failureCondition` that can never fail (`result[0] >= 0`); `failureLimit` ≥ the measurement count; no `inconclusiveLimit`; `dryRun:` metrics; a query without the canary selector; Flagger `metrics: []`; `autoPromotionEnabled: true` with no `prePromotionAnalysis`
- a query with a zero fallback (`or vector(0)`, `scalar(`: an empty series reads as 0 and passes, `ZERO-FALLBACK`); a metric with neither `successCondition` nor `failureCondition` outside a `job` provider (`NO-CONDITION`); Flagger `skipAnalysis: true` (`SKIP-ANALYSIS`); a blue-green Rollout whose `autoPromotionEnabled` is left at its default `true` with no `prePromotionAnalysis` (`BG-AUTO-PROMOTE`); a **render-only** weakening, an overlay or values patch that raises `failureLimit` or drops the analysis on the prod render while the base stays sound (read the render row, not the source)
- pass: the template can fail on a static read, every selector grounds (observability `rule-inventory.py --check=selectors` when installed), and a 20 %-error canary aborts (L, else `NO-DATA(rollout)`)

### V290. Out-of-band apply into a controller-owned namespace: controller diff (`gitops-audit` §1)

Numbered after the last variant in the file (V289), not after V243; the numbers are never reused.
- an imperative write (`kubectl` / `oc` `apply`, `create`, `edit`, `scale`, `set image`, `set env`, `patch`, `replace`, `delete`, `annotate`, `label`, `rollout restart|undo`; `helm install|upgrade|rollback|uninstall`) in CI, a script or a Makefile against a namespace an Argo `Application` or a Flux `Kustomization` / `HelmRelease` deploys; `argocd app set|unset|patch`, or `argocd app sync --local|--revision|--prune|--force` (an override that lives in the Application, not git); `flux suspend` with no `resume` on every exit path
- the two outcomes the sync policy decides: `selfHeal: false` (the change persists and git stops describing prod) and `selfHeal: true` (the change is reverted on the next reconcile, silently)
- not variants: the controller's own install into `argocd` / `flux-system` (precedents § 52); a GitOps CI that only commits manifests (§ 23); a `--dry-run=client` render piped nowhere; a one-off `kubectl create job --from=cronjob/…` or `kubectl debug` (an untracked object: Hardening)
- tier S: the verb's line and the CD target's line (namespace, sync policy); tier L: on a scratch kind cluster with the controller installed, through an isolated `--kubeconfig=<scratch>` (never the default context), run the verb, then `argocd app diff <app>` / `flux diff kustomization <name> --path <dir>`
- pass: after the fix the change arrives through a commit, the same scratch run shows the CD target `Synced` with an empty controller diff, and the imperative line is gone from CI and scripts (or targets a namespace no CD target owns); without a scratch controller the row stays `[report-flagged]` with `NO-DATA(controller)`
