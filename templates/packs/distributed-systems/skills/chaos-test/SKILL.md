---
name: chaos-test
description: "Breaks one dependency of a running service on purpose (network cut, latency, killed worker, cache or broker down) and measures before, during and after. For a new outside dependency or before a busy event. Not a code review (@resilience-reviewer)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# chaos-test

"Held" or "failed" comes from three sets of numbers taken in this run: before, during and after. Nothing else is a verdict.

## Where it may run (read first)

The default target is this machine: the service, its dependencies in containers, and Toxiproxy between them. A shared cluster, a staging account or a hosted chaos tool is used only when the user names it in this session. The machine's default kube context or cloud profile may be a real one: reaching it is an incident.

- **Every Bash block that may run `kubectl`, `helm` or a chaos-mesh CLI starts with this line.** A `get` reaches the current context too:
  ```bash
  export KUBECONFIG="$CHAOS_KUBECONFIG"; [ -n "$CHAOS_KUBECONFIG" ] && [ -s "$CHAOS_KUBECONFIG" ] && [ "$(cd "$(dirname "$CHAOS_KUBECONFIG")" && pwd)/$(basename "$CHAOS_KUBECONFIG")" != "$HOME/.kube/config" ] && [ "$(kubectl config current-context)" = "$CHAOS_CONTEXT" ] || { echo "HALT: CHAOS_KUBECONFIG/CHAOS_CONTEXT unset, empty, the default file, or naming a context the user did not give"; exit 1; }
  ```
  The user gives both values in this session (a throwaway kind cluster's own file is fine). On `HALT`, run nothing on a cluster, say which condition failed, and print the commands that would have run.
- Never pass `--context` to switch into a context the user did not name.
- **Docker:** `docker context show` first. Go on only when it is the local engine (`default`, `desktop-linux`, `colima`, `orbstack`) and `DOCKER_HOST` is unset.
- **Cloud** (Gremlin, AWS FIS): only an account and profile the user names.
- Starting Docker or a VM is a side effect: say so, and stop what this run started.

## Stop when

- The target is production with no agreed window and no word to customers.
- The load is under 10% of production requests per second. The failure will not show.
- Any of the three sets of numbers is missing. Then there is no verdict.
- A fix is claimed and the same experiment was not run again.

## Steps, one experiment at a time

1. **One hypothesis with numbers.** "Redis gone for 60 s: errors under 1%, p99 under twice the baseline, no error page."
2. **Set up**, and point the service at the proxy port (the project's own Testcontainers setup is as good; it has a Toxiproxy module):
   ```bash
   docker context show   # stop unless local
   docker network create chaos-net
   docker run -d --name chaos-redis --network chaos-net redis:7-alpine
   docker run -d --name chaos-toxiproxy --network chaos-net -p 8474:8474 -p 26379:26379 ghcr.io/shopify/toxiproxy:2.12.0
   toxiproxy-cli create -l 0.0.0.0:26379 -u chaos-redis:6379 redis
   ```
3. **Baseline:** `k6 run --duration 5m --vus 50 load.js | tee baseline.txt`, or the project's load tool. Load that is not shaped like real traffic misleads.
4. **Break it, under the same load:** `toxiproxy-cli toxic add -t timeout -a timeout=0 --downstream redis`, 60 s, `toxiproxy-cli toxic remove -n timeout_downstream redis`. A process instead of a network: `pumba kill --signal SIGKILL <container>` on the local engine. On a cluster the user named: the line above, then `kubectl apply -f experiments/<name>.yaml`.
5. **Compare** error rate, p50, p95, p99, retries, queue depth, pool use and the effects themselves (orders made once, mails sent once). Then five minutes after recovery.
6. **Find the line** that failed, as `path:line`.
7. **Clean up, always:** `toxiproxy-cli list` shows no toxic; stop and remove the two containers and the network of step 2; on a named cluster `kubectl get networkchaos`, behind the line above, shows none. A tool stopped halfway leaves its rule behind.
8. After the fix, run the same experiment again.

Worth breaking beyond a cut: 500 ms added to the database; 5% loss to an outside API; the connection pool used up; a worker killed between its effect and its ack (the redelivery must find the effect once: `V303`); a deploy under load.

## Output

```
Experiment: Redis cut for 60 s (toxiproxy timeout)    Target: local, docker context default
Hypothesis: errors < 1%, p99 < 2x baseline
Before (5m, 50 VUs): error 0.02%  p50 38ms   p95 88ms  p99 121ms
During (60s):        error 18%    p50 410ms  p95 1.8s  p99 4.2s    FAILED
After (5m):          error 0.04%  p50 41ms   p95 92ms  p99 130ms
Cause: src/cache/fallback.ts:41 calls the database with no timeout; the pool is used up by the retries.
Actions: 1. a 200 ms timeout there  2. a cap on parallel fallback reads  3. this experiment again
Clean-up: no toxics, containers removed
```
