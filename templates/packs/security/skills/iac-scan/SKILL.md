---
name: iac-scan
description: "Checks Dockerfiles, compose, Kubernetes, Terraform, cloud and nginx config for security: root containers, open ports, public storage, wide rights, secrets in config, proxy mistakes. Not for health checks, limits or rollout."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: iac-scan

The code is right, and the file that decides **where it runs, who can reach it and with what power** is wrong.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/iac-scan.sh <root>`; group 1 is the inventory, and each later group feeds the class one below it (2 → §1 … 8 → §7). `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

- The script prints a scratch folder. Proxy config inside YAML and rendered Kustomize land there: `edge/deploy__k8s__edge.yaml.conf:88` is `deploy/k8s/edge.yaml:88`. Render Helm there too (`helm template <chart> -f <values>`). `NOT-RENDERED`: apply the overlay by hand and mark §3 `partial (unrendered)`.
- Scanners already installed: [`references/scanners.md`](references/scanners.md) has the ways each reads nothing and exits 0. Never install, pull or download one. **A scanner that read zero files is NOT-RUN**, and a rule id alone is not a finding.

## Classes (the number is the §)

1. **Dockerfile.** The **final** stage runs as root, or `USER` is set only in the builder (2a follows stages; `INHERIT-EXTERNAL` means read the base image's own user); lower when the pod sets `runAsNonRoot`. A secret in `ARG` or `ENV`, or copied in by `COPY . .` with no `.dockerignore` line: critical. `curl … | sh`, `ADD https://`, no digest.
2. **Compose.** A port with no `127.0.0.1:` (Docker's rules come before the host firewall); critical with a default password, `privileged` or `docker.sock`. A stack only developers run drops one level.
3. **Kubernetes**, on the rendered output: pod power, a literal or committed secret, exposure, RBAC wildcards. **Blast radius** (medium; high when the report also holds a way in, named in both rows):
   - 4j: image by tag, so whoever pushes the tag owns the next pull.
   - 4k, 4n: a NetworkPolicy rule with peers and no ports, ports and no peers, or a CIDR of /20 or wider.
   - 4l: logs or metrics backend with auth off.
   - 7f: one credential held by the public edge and the app, by Secret name or by the same datastore user in two runbook Secrets. Confirm the host.
   - 4m: migrations run as the runtime database role, which can then switch off row security; a backup job with the admin credential.
4. **Terraform, CloudFormation, Pulumi.** `http_tokens = "optional"` is critical when `ssrf-scan` finds a user-supplied fetch there. 5g: mutable registry tags. **5h:** a DNS record to a third-party name nothing here declares can be claimed by a stranger. Also what the app writes under a "public" prefix, dumps in the app's own bucket, an app key that can change bucket policy. **No IaC:** the runbook's commands (1g) are the plan. 80 and 443 on a public balancer are intended.
5. **CI workflows** → [`ci-security-scan`](../ci-security-scan/SKILL.md), which rates them; group 6 is only its candidate list.
6. **Edge config.** Critical: nginx `location /x` without a final slash over `alias /y/;` (`/x../` escapes); a proxy to an admin or metrics port with no auth; Caddy `admin 0.0.0.0`; Traefik `api.insecure`. High: ingress-nginx snippets allowed (anyone who creates an Ingress reads the controller's token); **a shared cache on a signed-in route** (7h) that ignores the auth header, cookie, `Set-Cookie` or `Cache-Control` (settle it with two identities on one URL). Medium: an `add_header` in a `location` drops the server's headers; **client address behind a CDN** (7e): proxy and app must trust exactly the hops in front, or every per-IP limit keys on the CDN. Low: version shown.
7. **Env files that ship:** `.env` tracked or inside an image (critical); real values in an example file. The value → `secret-scan-method`, rotation first.

**Never** write into the repo (`gixy --fix`, `helm dependency update`), print or rotate a secret value, or touch a cluster. List every suppression comment with what it hides. Without the devops pack say `built image: not scanned`.

## Output

```
iac-scan — <repo>@<sha>
Tool ledger: trivy 0.74.0 RAN exit 0 · 7 targets · checkov NOT-INSTALLED (pipx install checkov)
1. deploy/nginx/site.conf:10   [report-with-fix]  critical
   §6 — location /static + alias /var/www/static/; → /static../app/.env leaves the root.
   Fix: location /static/ { alias /var/www/static/; }
Class coverage: §1 checked (9 hits → 3) · §4 N/A (no Terraform, CloudFormation, Pulumi) · … all seven
```

For a manifest add the field path. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
