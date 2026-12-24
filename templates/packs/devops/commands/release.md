---
description: Production progressive release (canary, blue-green, flag ramp) of a READY run, plan by default, H3 per step.
kind: command
pack: devops
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
disable-model-invocation: true
---

# /release

> **The project's own release rule wins, and it lives in the project, never in this file** (a refresh
> replaces this file). First read the project's `CLAUDE.md` with what it imports, and the `git` block of
> `.claude/task-flow.json` (`branchFrom`, `branch`, `prTo`). Where the project names its own release flow,
> script or pipeline, that is the release: say so in the first line with `CLAUDE.md:<line>`.
> `--execute` and `--resume` are refused, a plan is offered only where the rule leaves room for one,
> and the run ends `Result: PROJECT-OWNED`. Where the rule and a step below differ, follow the rule and
> name the difference. No rule found: say so and go on.

## The Premise

A deploy puts an artifact on servers; a release puts users on it, in steps small enough that a bad one hurts a few percent for a few minutes. It refuses what was not proved, it only plans unless told `--execute`, and a person approves each step that changes production (H3).

Staging is `/deploy-stage`; a bad production deploy is `/rollback-deploy`; during an incident, mitigate first. A change with no run directory has no verdict: use the project's pipeline.

```
/release                          # plan for the newest run with a PASS verdict; nothing runs
/release --run=<run-id>
/release --strategy=canary|blue-green|flag-ramp|rolling
/release --steps=1,5,25,50,100    # default: canary 5,25,50,100 · flag ramp 1,5,25,50,100
/release --hold=10m               # least time per step; analysis may extend it, never shorten it
/release --execute                # do the plan, one approved step at a time
/release --resume                 # from the last PROMOTED step in release.md
```

## Phase 1: The gate

Read `ai/runs/<run-id>/run.json`, `verdict.json`, `release.md` and `.claude/baselines/main/manifest.json`. Every line needs evidence. Any failure is `NOT READY`, naming **all** failing lines.

| # | Passes when | If not |
|---|---|---|
| **G-R1 Verdict** | `verdict.json` is `refract/verdict/v1`, mode `acceptance`, `PASS`, and still true for HEAD: `python3 .claude/scripts/gate-check.py --ci --base=<production sha> --only=G0,G1,G15 --json` gives G0 and G1 PASS | Missing, CONCERNS, FAIL or STALE. CONCERNS passes only with a person's waiver in `run.json` `waivers[]` (owner, reason, ticket, expiry within 30 days) |
| **G-R2 Baseline diff** | `gate-check.py --ci --only=G14,G4`: each PASS, N-A with a reason, or explained by a criterion's `changes_baseline`. Copy explained changes into `release.md` § Behaviour changes | An unexplained change; `UNVERIFIED` blocks at T2 and T3 |
| **G-R3 Staging proof** | `ai/runtime/deploys.md` has a staging row for this **digest**, GREEN, whose gate said `GREEN — PRODUCTION-GRADE` | Name the unmet S lines |
| **G-R4 Rollback path** | `/rollback-deploy` steps 1 to 4 (dry run) for production: a healthy target, R1 to R3 PASS. Copy R4's work into the plan | An R1 stop means a contract migration is in this release: ship it later, on its own |
| **G-R5 release.md** | It names the flag or kill switch, migration order, rollback, staging checks, SLO and alert links, the success metric and its counter-metric. Required at T3; at T2 list what is missing | Write the missing parts as `DRAFT` and stop |
| **G-R6 SLO source** | `ai/runtime/slos.md` has a row for each service touched, with burn rules | Use explicit error and latency limits from `release.md`; the result can then never be `SLO-VERIFIED`. `/add-slo` makes one |
| **G-R7 Readiness** | product pack installed: `readiness-score.py --feature=<slug>` exits 0 | List the failing rules; a GA feature below silver is NOT READY |
| **G-R8 Notes answered** | `python3 .claude/scripts/task-file.py check <file> --stage=release` exits 0 for every task file changed since the production sha (`git diff --name-only --diff-filter=d <production sha>..HEAD -- <folder of "taskFile" in task-flow.json, default ai/tasks>`). None changed, or no script: N-A, said | `NOT READY (a note waits)`: print each note whole; the answer goes on its row, `go: <their words> (the <role> <date>)` |

## Phase 2: The plan

Find the deploy roots as `/deploy-stage` does. Choose the strategy the platform supports; the step and abort commands per platform are in [`release-full.md`](../../../snippets/release-full.md). Check each command against the installed CLI's `--help`, or mark it `[cli-unverified]`.

- A flag that already guards the risky path: ramp the flag. Its kill switch moves no artifact.
- A canary whose analysis cannot fail (`progressive-delivery` §5) is refused; do the analysis below by hand at each pause.
- Migrations go first and only add. A migration that removes ships in a later release.

**A plan never reaches a cluster or a cloud:**

```bash
SCRATCH=$(mktemp -d); export KUBECONFIG="$SCRATCH/empty-kubeconfig"; : > "$KUBECONFIG"    # always first
RS=.claude/skills/k8s-render-scan/scripts/render.sh                # the infrastructure pack's renderer
if [ -f "$RS" ]; then bash "$RS" . --out="$SCRATCH"
else echo "render.sh absent: the infrastructure pack ships it (/setup-project --include=infrastructure); rendering by hand"; fi
# without it: kubectl --kubeconfig="$KUBECONFIG" kustomize <prod overlay>  |  helm template --kubeconfig "$KUBECONFIG" <chart> -f <prod values>
```

Write it to `release.md` § Rollout plan and print the gate lines, then each step with its command, `H3`, hold and abort, then the rollback target. End `Result: PLAN`.

**Each step is judged on the canary alone and against stable**, over the hold:

```
PROMOTE  requests ≥ min_requests  AND  error_ratio ≤ (1 − objective) × fast_factor
         AND  error_ratio ≤ max(2 × stable, 1 − objective)  AND  latency within its limit  AND  no page-level alert
ABORT    error_ratio > (1 − objective) × fast_factor   OR  a page-level alert fires
HOLD     fewer than min_requests: extend. Never promote on no data
```

`fast_factor` is the SLO's own fast page factor (14.4 for the usual set over 30 days; computed, not copied). `min_requests` defaults to `⌈1 / (1 − objective)⌉`. Limits change in `release.md` § Analysis, never in the middle of a step.

## Phase 3: `--execute`

Never from a subagent, never with prompts turned off, never several steps at once. Run the gate again first. Then for each step:

1. Print the command, what it touches and its abort command.
2. Run it. `.claude/hooks/guard-irreversible.sh` asks; that approval is H3. Declined: `HALTED (H3 declined at step N)`, not retried, not reworded.
3. Add `{gate: "H3", by: "human", at, artifacts: [{path: "ai/runs/<id>/release.md", sha256}]}` to `run.json` `approvals[]`.
4. `monitor-deploy` for the hold, then judge. PROMOTE: next step. HOLD: extend, up to six holds, then HALTED. ABORT: run the abort command (H3 again), watch it to GREEN, stop, and print `/rollback-deploy --env=production` for the person to type.

The metric source cannot be read: HOLD, never healthy. The abort fails: HALTED, with the platform's manual traffic reset.

## Phase 4: Record

- `ai/runtime/deploys.md`: one row per executed release (ABORTED and HALTED too), `env = production`, the verdict from the last `monitor-deploy`. None for plans or NOT READY.
- `release.md`: § Rollout plan, § Step log (time, command, approval, numbers, decision), § Post-release (success metric and counter-metric at their review time). `run.json`: approvals and phase P13. `ai/_history.md`: `<iso> release <run-id> <strategy> → <result>`.
- An aborted release goes to `/postmortem`.

## Result

Exactly one `Result:` line. A RELEASED whose steps show no numbers is not valid.

- **`RELEASED — SLO-VERIFIED`**: every gate line passes, every step was promoted on the SLO, 100 % held.
- **`RELEASED — UNVERIFIED-ANALYSIS`**: at 100 %, but on explicit limits (G-R6 unmet).
- **`ABORTED — RECOVERED`**: a step aborted and GREEN was seen after it.
- **`HALTED`**: stopped in the middle. Say what is deployed, who serves which share of traffic, and the one command that undoes it.
- **`NOT READY`**: every failing gate line.
- **`PLAN`**: nothing ran.
- **`PROJECT-OWNED`**: the project has its own flow; its name, where the rule is written, and whether a plan was offered.
