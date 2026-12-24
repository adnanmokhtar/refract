---
description: Deploy the current branch to staging. Finds how the project deploys, checks the tree and CI, deploys, watches health, rehearses the rollback, and says whether the result is safe for production or only working. Stops on red. Pairs with /rollback-deploy.
kind: command
pack: devops
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
disable-model-invocation: true
---

# /deploy-stage

Staging only. "Deploy to production" goes to `/release` or the project's own release steps; "rollback" to `/rollback-deploy`; "just watch it" to the `monitor-deploy` skill. Not for use during an incident.

## Flags

`--branch=<name>` · `--commit=<sha>` · `--watch=<duration>` (5 minutes, up to 60) · `--no-monitor` (ends INCOMPLETE) · `--allow-dirty` · `--skip-ci-check` (emergencies)

## Phase 1: Before

Stop, saying which, when one of these fails:

- The working tree is clean. Commit first or use a fresh worktree; never `git stash`.
- CI is green on the commit being deployed. Where the project runs its checks from its own script with CI off (`CLAUDE.md` says so), that script's green record for this commit counts instead.
- The target answers and you have access.
- No other staging deploy is running.

**Find how it deploys**, never from a guessed folder: `_extracted-codebase.md § Deploy`, else `rg --files -g 'Chart.yaml' -g 'kustomization.y*ml' -g '*compose*.y*ml' -g 'Dockerfile*' -g 'vercel.json' -g 'netlify.toml' -g 'serverless.yml' -g 'fly.toml' -g '!**/{node_modules,vendor,fixtures,testdata}/**' .` and the CI job whose environment is staging. Nothing found: stop and point to `/setup-project --refine`. On Kubernetes the render comes from the infrastructure pack; without it, the hand render in the side file is used.

## Phase 2: Deploy and watch

1. Build the artifact once, or take the one CI built. Record its **digest** and deploy by digest.
2. Deploy with the project's own command.
3. Run the `monitor-deploy` skill for the window: readiness, health, error rate, latency, logs.
4. A breach that lasts: `Result: RED`, with the log lines, and `/rollback-deploy --to=<previous>` for the user.

**Stopped after the deploy command ran? Say three facts:** what is deployed, what is serving traffic, and the one command that undoes it here. Helm without `--atomic` leaves the new manifest applied and the release `failed`: `helm rollback <release> <previous>`. `kubectl` leaves old pods serving only until the rollout finishes: `kubectl rollout undo deploy/<name>`. A platform deploy may or may not hold the alias: say which.

## Phase 3: Is it safe, or only working?

Health is the floor. The result is `GREEN — PRODUCTION-GRADE` only when all five lines pass, each with its evidence. How each is read, and the reads to use when an owner pack is missing: [`safe-delivery-full.md`](../../../snippets/safe-delivery-full.md).

| # | Passes when |
|---|---|
| **S1 Rollback exercised** | `/rollback-deploy --dry-run` names a real earlier revision, says from which record it was healthy, and R1 to R3 pass; then it was really flipped back, watched to GREEN, and rolled forward |
| **S2 Health and readiness** | `monitor-deploy` polled it live, **and** the platform holds a readiness check for the next rollout |
| **S3 Resource requests** | Every served container has CPU and memory requests and a memory limit (a missing CPU limit is not a fault) |
| **S4 No plaintext secrets** | Every secret comes by reference, in the manifests and the compose file staging loads |
| **S5 Reproducible build** | What runs is the digest that was built once and scanned, from a frozen install |

`/rollback-deploy` is typed by people, so the dry run and the drill are done here: read `.claude/commands/rollback-deploy.md` and follow its steps 1 to 4 in this session. A first deploy has nothing to go back to: S1 is `INCOMPLETE (rollback-unexercised)`, never a made-up pass.

Then dispatch `@deployment-engineer` with the evidence. It decides: its INCOMPLETE is this run's INCOMPLETE. Not installed: apply the table yourself and mark the result `[self-adjudicated]`.

## Phase 4: Record

- **`ai/runtime/deploys.md`, one row for every deploy**, RED and INCOMPLETE too. Create the file with its header if it is missing: the next rollback finds its healthy target here.

  | when (ISO) | env | revision (the platform's own selector) | artifact ref (immutable) | commit | verdict |
  |---|---|---|---|---|---|

  The revision is what the platform accepts back (`helm history` number, rollout revision, deployment id). The verdict is what `monitor-deploy` saw, never the deploy tool's exit code.
- `ai/_history.md`: `<iso> deploy-stage <branch>@<commit> → <result>`.
- The same error in three deploys, or staging red after green checks again and again: say that configuration differs between environments.

## Output

```
/deploy-stage --branch=feature/refund-button
Before:    tree clean · CI PASS (#1842) · target: Helm chart helm/web, staging
Deployed:  web@sha256:9f2c… (abc1234) · rollout 3/3
Watched:   5 min · /healthz 200 ×20/20 · errors 0.02 % · p95 145 ms (baseline 152)
Safe-Delivery Gate:
  S1 Rollback exercised  PASS        rev 41, healthy per ai/runtime/deploys.md:88; R1-R3 PASS; flipped, GREEN in 90s, rolled forward
  S2 Health/readiness    PASS        polled; readiness probe at helm/web/templates/deploy.yaml:38
  S3 Resource requests   UNMET       api: no memory request (helm/web/values.staging.yaml:14)
  S4 Secrets sourced     PASS        0 rows for render-staging [self-policed]
  S5 Reproducible build  PASS        digest from CI = scanned digest; frozen install Dockerfile:12
Result: INCOMPLETE — healthy, not production-grade. Unmet: S3.
Rollback: /rollback-deploy --to=def5678
```

Each line is `PASS <evidence>`, `UNMET <what, where>`, `INCOMPLETE <why it could not be exercised>` or `SKIPPED — UNVERIFIED <why>`. A GREEN with a line that has no evidence is not valid: run it again. `--no-monitor` ends `INCOMPLETE (unverified-deploy)`. Never round a working deploy up to GREEN.
