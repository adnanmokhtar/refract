# Safe delivery: how S1 to S5 are read

Read by `/deploy-stage` (staging) and `@deployment-engineer` (the environment it judges). `<env>` is that environment.

## Render first

S2 to S5 read what is really deployed, not source folders: a field an overlay or values file sets exists only in the render. It runs offline; the first line keeps every later command away from a cluster.

```bash
SCAN=$(mktemp -d); export KUBECONFIG="$SCAN/empty-kubeconfig"; : > "$KUBECONFIG"   # always first
RS=.claude/skills/k8s-render-scan/scripts/render.sh                # the infrastructure pack's renderer
if [ -f "$RS" ]; then bash "$RS" . --out="$SCAN"                   # render-<env>.yaml per environment
else echo "render.sh absent: the infrastructure pack ships it (/setup-project --include=infrastructure): rendering by hand"; fi
# without it: kubectl --kubeconfig="$KUBECONFIG" kustomize <root> > "$SCAN/render-<env>.yaml"
#             helm template --kubeconfig "$KUBECONFIG" <chart> -f <values file> > "$SCAN/render-<env>.yaml"
```

A root that fails to render makes S2 to S5 `SKIPPED — UNVERIFIED (render failed: <root>)`, never PASS. No Kubernetes: read the compose file that environment loads, or the platform's config file.

## What each line needs

Cite an owner's row only if that skill ran in this session; otherwise use the hand reads below, marked `[self-policed]` and `<class> (owner pack <x> not installed)`.

| Line | Evidence | Owner rows, when installed |
|---|---|---|
| S1 | A target id from the platform's history. Its health from the deploy ledger, a `monitor-deploy` GREEN record or the platform's deployment status, in that order: history lists revisions, not health. R1 to R3 of the rollback gate pass. The flip was made, watched to GREEN and rolled forward. No earlier healthy revision, health not found, a gate stop or no drill: `INCOMPLETE (rollback-unexercised)`, naming which | `release-integrity-scan` §7: the earlier digest is still kept |
| S2 | The poll line (`200×N/N`, `k/k READY`) **and** a readiness probe on the served container. A Dockerfile `HEALTHCHECK` counts only under Compose, Swarm or ECS; Kubernetes ignores it | infrastructure `k8s-availability-scan` §2 (K-READINESS-MISSING, K-PROBE-STARTUP); `compose-scan` §2; a liveness check that calls a shared dependency: performance `request-path-scan` §15; readiness that always says 200: observability `metric-hygiene-scan` §7 |
| S3 | CPU and memory requests, and a memory limit where nothing sets a default. Compose `mem_limit` and platform memory settings are read by hand | infrastructure `k8s-availability-scan` §1 (K-RES-MISSING, K-QUOTA-SHAPE) |
| S4 | `secretKeyRef`, a secret manager, a sealed secret, SOPS or the platform's store; never a value in the file. Never print the value | security `iac-scan` §3 on the render, §2 on compose, `secret-scan-method` |
| S5 | A digest, equal to the scanned one. A tag, even a commit tag on a registry that allows overwrites, has no fixed rollback target | security `iac-scan` §3 (4j); `release-integrity-scan` §4; `container-build-scan` §4 |

Always cite the source `file:line`, not a line of the render.

## Hand reads, when an owner pack is missing

Every hit is a place to read, not a finding.

```bash
R="$SCAN/render-<env>.yaml"
rg -n '^\s*(-\s*)?(kind|name|image|readinessProbe|livenessProbe|startupProbe|resources|requests|limits|cpu|memory):' "$R"   # S2, S3: read every container
K='[\w.-]*(?i:password|passwd|secret|token|api[_-]?key|private[_-]?key|credentials?)(?![\w.-]*(?i:_path|_file|_ref|name|keyref|ref)\b)[\w.-]*'
rg -n --pcre2 -g '*compose*.y*ml' -g '!**/{node_modules,fixtures,testdata}/**' -e "(?<![\w\${/.-])${K}\s*[:=]\s*(?![\x22\x27]?\\$)[\x22\x27]?[^\s\x22\x27#\$\{][^\s\x22\x27#]*" "$R" .   # S4: one-line literals
rg -n -U --pcre2 -e "-\s*name:\s*[\x22\x27]?${K}[\x22\x27]?\s*\n\s*value:\s*(?![\x22\x27]?\\$)[\x22\x27]?[^\s\x22\x27#\$]" "$R"   # S4: k8s name/value pair
rg -n --pcre2 '^\s*(-\s*)?image:\s*[\x22\x27]?(?![^\s\x22\x27]*@sha256:)\S' "$R"   # S5: no digest
```
