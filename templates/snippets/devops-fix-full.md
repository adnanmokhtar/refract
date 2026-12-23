# /devops-fix: the fix for each class, the checks on the fix, the closure table

Read by `/devops-fix` once per run, before the first fix.

## The fix for each class

T: a script or tool exit. R: a sandbox run. B: a built image or a registry read. A: a settings read. S: read in the code. "STOP" means ask the user first (`/devops-fix` § 2).

| Class (detector §) | Oracle (V, tier) | The fix, at the shared unit |
|---|---|---|
| Masked non-domain gate (`pipeline-integrity-scan` §1) | Seeded failure V209 (R) + graph | Remove the mask at the gate (the scanner's exit flag, the step's `continue-on-error`); keep `|| true` on idempotent cleanup (precedents § 13) |
| Shell exit lost (§2) | Shell probe V210 (T) + `--shell-of` pipefail=yes | `shell: bash` at the job's `defaults.run.shell` (or the step), or `set -o pipefail`; the platform row named |
| Required check skipped or never reported (§3) | Required-check join V211 (A + R) | An aggregator with `if: always()` that fails on any `needs.*.result` other than success (precedents § 9–§ 10). The required set itself is a setting: STOP |
| Deploy or publish not gated (§4) | Seeded failure V212 (R) + `--check=deploy-gate` (T) | `needs:` on the test job, the status function removed from the deploy job |
| Unvalidated ref (§5) · schedules (§8) | Settings read V215, V216 (A) + dispatch refusal | A `choice` input or an ancestry check (`git merge-base --is-ancestor`); a trigger or branch filter change is STOP |
| Timeouts, waits (§6) · matrix (§7) | Graph V213, V214 (T) | `timeout-minutes` within `THR-CI-JOB-TIMEOUT`, `--timeout` on every wait; the matrix read from the declared runtime file |
| Cache keys, layer cache (`pipeline-cache-scan` §1–§2) | Cache probe V217 (R) + `--check=cache-keys` (T) | Cache the download cache (`setup-*` `cache:`), key on the lockfile hash + `runner.arch` + the runtime major, always run the install, guard on `!= 'true'`; `cache-to: type=gha,mode=max,scope=<image>` |
| Superseded runs, affected (§3) · speed (§4) | Affected probe V218 (R) · run timing V219 (A) | PR concurrency on `github.workflow` + PR number with cancel; `fetch-depth: 0` + a real base for affected. Speed is report-only without a measurement |
| Release ref, versions, idempotence (`release-integrity-scan` §1–§3) | V220 (A), dry run V221 (T), re-run idempotence V222 (R) | An ancestry check on the tag job; one version source; an existence guard (`--skip-existing`, `npm view`). A tag pattern or ruleset is STOP |
| Shipped ≠ tested (§4) | Digest continuity V223 (B) | One `push-by-digest` build; scan `…@${{ steps.build.outputs.digest }}`; deploy that digest: never a rebuild |
| Provenance, verify, automation, retention (§5–§7) | Verify negative test V224 (B), release PR checks V225 (A), rollback resolve V226 (B) | `--certificate-identity '<workflow>@<ref>'` + the issuer, by digest, cosign ≥ 3.1.3; retention keeps N-1 by digest. A token type or retention rule is STOP |
| Migration topology (`deploy-safety-scan` §1) | Scale cold start V227 (R) | One migration Job applied alone and waited on before the rollout, a platform release phase, or a runner lock with one leader: out of the boot path and the initContainer. A runner change is STOP |
| Deploy concurrency (§2) | Graph V228 (T) + two-push race (R) | A job-level group keyed on the environment, `cancel-in-progress: false`; the PR workflow keeps its cancel. Queueing prod deploys is STOP |
| Environment, rollout gate (§3–§4) | Settings V229 (A) · rollout red V230 (R, scratch kind) | `kubectl rollout status --timeout` after the verb, a smoke that asserts the deployed version. An environment added or renamed is STOP |
| Shutdown code (§5) · PID 1 (`container-build-scan` §2) | Stop timing V231 (B) | `app.enableShutdownHooks()` or a handler that awaits `close()`; exec-form `CMD` behind `tini` or `exec "$@"` in the entrypoint |
| Config and runtime parity (§6) | Declared-keys boot V234 (B) | The key declared in the config schema, `.env.example` and every overlay; a secret value is security's |
| Image classes (`container-build-scan` §1, §3–§10) | V235–V243 (B; V237 T) | A numeric `USER` in the shipped stage; manifest-first `COPY` + `.dockerignore`; `--frozen-lockfile` / `npm ci` in the build stage; a HEALTHCHECK binary the base ships; a base or runtime major change is STOP |
| Compose (`compose-scan` §1–§7) | Compose config / wait V241 (R) | `depends_on: { db: { condition: service_healthy } }` + a healthcheck; the explicit `-f` set on the host; `${VAR:?}` for required keys |
| Canary gate, flags (`progressive-delivery` §5, §8) | Canary checks V232 (S + L) · provider-error default V233 (R, unit) | A `successCondition` that can fail and `failureLimit` below `count`, queries grounded with observability `rule-inventory.py`; the safe default in code |
| Out-of-band apply (`gitops-audit` §1) | Static trace (S) + `argocd app diff` on a scratch controller | The change committed to the path the controller syncs; removing an imperative prod line from a script is STOP |

A flag whose default is unsafe is fixed in code. A canary query is checked against real metric names with the observability pack's `rule-inventory.py` when it is installed.

## The four checks on the fix's own diff

`G=.claude/scripts/ci-graph.py`, `TI=.claude/scripts/test-integrity.py`, `OC=.claude/scripts/oracle-check.py`; each falls back to `$HOME/.claude/templates/repo-baseline/.claude/scripts/<name>`.

```bash
python3 "$TI" --base="$FIX_BASE" --json      # deleted test or case, fewer assertions, new skip/only/xfail, removed CI test step
python3 "$OC" --base="$FIX_BASE" --json      # no-assertion, weak-oracle, tautology in every case this fix added or touched
git diff -U0 "$FIX_BASE" | rg -n --pcre2 '^\+(?!\+\+).*(?:\b(?:continue-on-error|allow_failure|continueOnError)\s*:\s*true\b|\|\|\s*(?:true|:|exit\s+0)\b|\bset\s+\+e\b|\bif\s*:\s*false\b|\bpaths-ignore\s*:|\bexit-code\s*:\s*[\x27"]?0\b|--exit-code[ =]0\b|--soft-fail\b|--no-fail\b|\btimeout-minutes\s*:|#\s*hadolint\s+ignore=|#\s*check=skip=|#\s*zizmor:\s*ignore|--no-verify\b|--insecure-ignore-tlog\b|--certificate-identity-regexp\b|\bretry\s*:|\bstop_grace_period\s*:|--passWithNoTests\b|\bcatchError\s*\(|\bpropagate\s*:\s*false|\breturnStatus\s*:\s*true|\bcancel-in-progress\s*:\s*true|\bwhen\s*:\s*manual\b)'
git diff -U0 "$FIX_BASE" | rg -n --pcre2 '^-(?!--)(?:\s{2}[\w-]+:\s*$|\s*-\s*(?:uses|run|name|script)\s*:|\s{4}name\s*:|.*\b(?:needs|requires|dependsOn)\s*:)'
git diff -U0 "$FIX_BASE" | rg -n --pcre2 '^[+-](?![+-]{2}).*\b(?:(?<![\w-])on|environment|permissions|secrets|id-token|contents|packages|tags|branches|branches-ignore|workflow_dispatch|resource_group|namespace|newTag|digest|imageTagMutability|min-versions-to-keep|countNumber|history-max)\s*:|^[+-](?![+-]{2})\s*FROM\s'
git diff --name-status "$FIX_BASE" | rg -n --pcre2 '^D\s|(?:\.github/workflows/|\.gitlab-ci|\.circleci/|Jenkinsfile|azure-pipelines|bitbucket-pipelines|release-please|\.releaserc|\.goreleaser|\.changeset/|kustomization\.ya?ml|values[^/]*\.ya?ml|Chart\.yaml)'
```

1. **`TI`, `OC`** exit 1: the finding does not close; restore what was removed, or ask. Exit 2: the check did not run, `blocked`.
2. **Weakened gates** (first search): each line is explained (`|| true` on cleanup, precedents § 13; `cancel-in-progress: true` on PR runs, § 15; a first `timeout-minutes` within `THR-CI-JOB-TIMEOUT`) or reverted.
3. **Removed jobs, steps and dependencies** (second search): each needs the user's yes, or is reverted.
4. **Lines that needed a yes** (third search, and the deleted or sensitive files of the last one): cite the yes, or show that the line is the finding's own fix and changes no target, permission, tag or retention.

Scripts missing: read `git diff -U0 "$FIX_BASE"` for removed assertions and new skips, run the searches, and mark the row `self-check: inline`.

## The closure table

```
| Finding | Class (detector §)          | Tier | Oracle: before → after                          | Variants   | Diff guard                 | Self-check (TI · OC · weak · rm · stop) | RE-DETECT        | State                              |
|---------|-----------------------------|------|-------------------------------------------------|------------|----------------------------|-----------------------------------------|------------------|------------------------------------|
| D-01    | deploy concurrency (dss §2) | T    | DEPLOY-CANCEL scope=workflow → no row           | V228 3/3   | job-scoped: 1 wf key named; +wf: exit 0 | 0 · 0 · 0 · 0 · 1 (approved)     | quiet + graph    | staged (PR-only)                   |
| D-02    | shell exit (pis §2)         | T    | V210 probe exit 0 → --shell-of pipefail=yes     | V210 4/4   | exit 0 (build)             | 0 · 0 · 0 · 0 · 0                       | quiet + actionlint | <sha> fix(ci)                    |
| D-04    | PID 1 (cbs §2)              | B    | docker stop 10.2 s / 137 → 0.2 s / 0            | V231 2/2   | n/a (no workflow)          | 0 · 0 · 0 · 0 · 0                       | quiet + --check  | <sha> fix(ci)                      |
| D-06    | migration topology (dss §1) | R    | Probe (written, not run): no --sandbox          | -          | -                          | -                                       | -                | open (sandbox owed)                |
| D-07    | environment (dss §3)        | A    | gh api …/environments/production: no reviewers  | -          | -                          | -                                       | -                | escalated: user applies the setting |
```

A finding is not closed when: nothing was seen failing first, a file of the same kind was not checked, something right before is now wrong, the guard or a self-check flagged or did not run, or the detector is not quiet. A settings row closes only after the user applies it and a read shows it.

A class seen in two audits gets a decision record and its own CI check (`ci-graph.py --check=<code>`, `docker build --check`, a cold start with three replicas, a stop-time test).
