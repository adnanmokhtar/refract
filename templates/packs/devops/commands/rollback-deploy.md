---
description: Roll back an environment to its last healthy deploy. Decides whether going back is right, finds a target and proves it was healthy, checks that the old code can live with what the new one left behind, then reverts, watches it recover and writes it down. Pairs with /deploy-stage.
kind: command
pack: devops
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
disable-model-invocation: true
---

# /rollback-deploy

The code goes back; the database, cache, queue, flags and registry do not. So the revert is the last step, not the first.

```
/rollback-deploy                 # to the previous healthy revision
/rollback-deploy --to=<version>  # to a named revision, tag or deployment id
/rollback-deploy --env=staging   # default: the one /deploy-stage touched last
/rollback-deploy --dry-run       # steps 1 to 4 only; changes nothing
/rollback-deploy --force         # go on past an unverified target or an amber R4: name which. Never skips step 4
```

It reverts a deployment, not a commit.

## Steps

1. **How does it deploy?** `kubectl`, Helm, Compose, a serverless alias, a platform's promote, a release symlink. None found: stop and ask.

2. **Is going back the right move?** Yes by default. Not when:
   - the deploy ran a migration that cannot be undone or is half way: old code would meet a schema that is gone. Fix forward, and turn the behaviour off with a flag;
   - the fault is in config, a secret, a dependency or data: the old code reads the same broken input. Fix the input;
   - the fix is one understood line and the pipeline is faster than the outage allows.

   A kill switch that covers the bad path is faster than any of these: use it. Write the choice and its reason down.

3. **Which target, and was it healthy?** The platform's history gives an id; it does **not** say that revision was healthy. Health comes from, in this order: a `GREEN` row in `ai/runtime/deploys.md` or `ai/_history.md`, a `monitor-deploy` GREEN record, the platform's own deployment status (weaker). None: the target is **UNVERIFIED**; say so and stop unless `--force`.

4. **Can the old version live here?** Before anything runs:

   | # | Ask | Bad answer |
   |---|---|---|
   | **R1 migrations** | Compare the migration folder between the two revisions. Added nullable columns, tables and indexes are safe to leave. A drop, a rename, a new NOT NULL, a narrowed type is not | **Stop.** Show the manual repair (add the column back as nullable, then roll back) or fix forward. Never run a destructive down-migration by yourself |
   | **R2 target exists** | Is it still kept? `revisionHistoryLimit` (default 10, often set to 0), `helm history`, the registry's cleanup rule | **Stop.** Nothing to go back to; a fresh deploy of the old commit needs its image |
   | **R3 fixed reference** | A digest, or a tag that now points at the bad build? `crane manifest <repo>@<digest>` must answer. If `release-integrity-scan` ran, read its §7 and §4 rows | **Stop** until it is a digest: going back to a moved tag redeploys the bad build |
   | **R4 shared state** | Did the new version write something the old one cannot read: cache or session entries, queued messages, flags it switched, an API answer clients already use? | **Amber.** Name what must happen with the revert: flush or rename the cache keys, pause the consumer, set the flag back |

   `--dry-run` ends here with the target and the four answers.

5. **Show it, then ask**: from, to, how its health is known, the exact command, what it touches, the R4 work. Production, or skipping revisions, always needs a clear yes.

6. **Revert**, one native operation:

   | Platform | Previous | A named one |
   |---|---|---|
   | Kubernetes | `kubectl rollout undo deployment/<name>` | `… --to-revision=<N>` from `kubectl rollout history` |
   | Helm | `helm rollback <release>` | `helm rollback <release> <revision>` from `helm history` |
   | Compose, ECS, Nomad, a platform | redeploy the previous **digest** | `@sha256:<digest>` |
   | Serverless | alias to the previous version | alias to that version |
   | Managed platform | promote the previous deployment | its deployment id |

   Take the id from the platform's output, never from arithmetic.

7. **Watch until green** with `monitor-deploy`, and `smoke-verify` when it fits. Recovered means seen, not exit 0. No health signal: `unconfirmed`. Not recovered: do not go further back; the fault is probably not in the code. Look for the cause.

8. **Write it down**, stopped runs too: `ai/runbooks/<date>-<env>-rollback.md` with what failed, the choice in step 2, the target and its health, the four answers, the recovery, what follows. Add the row to `ai/runtime/deploys.md` (create it if missing; the columns are in `/deploy-stage`).

If it cannot be reverted by a native operation, say so and list the manual steps. Never report a rollback that did not restore the earlier artifact.

## Output

```
/rollback-deploy --env=prod
Mechanism:  Helm (web, ns prod)      Decision: ROLLBACK (fault is in the code; fix ETA 25m)
Current:    rev 42 (def5678)         Target: rev 41 (abc1234), GREEN per ai/runtime/deploys.md:88
  R1 migrations    PASS   adds nullable users.phone2: safe to leave
  R2 target        PASS   in helm history; image kept
  R3 fixed ref     PASS   web@sha256:9f2c…
  R4 shared state  AMBER  sessions written as v2: flush sess:v2:* with the revert
Ran:        helm rollback web 41
Recovery:   3/3 ready · /healthz 200 ×20/20 · errors 0.06 %
Result:     RECOVERED (seen GREEN, 94s) | DRY-RUN | HALTED (<R#>) | UNCONFIRMED
Written:    ai/runbooks/2026-08-22-prod-rollback.md
Next:       (1) make the session reader accept both formats before trying rev 42 again
```
