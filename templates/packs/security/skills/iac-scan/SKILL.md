---
name: iac-scan
description: "Use when asked to check Dockerfiles, compose, Kubernetes, Terraform, cloud or nginx config for security: root containers, open ports, public storage, wide rights, secrets in config, proxy mistakes."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: iac-scan

The fault: the code is right, and the file that decides **where it runs, who can reach it and with what power** is wrong.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/iac-scan.sh <root>`; group 1 is the inventory, and each later group feeds the class one below it (2 → §1 … 8 → §7). `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. The script prints a scratch folder. Proxy config embedded in YAML and rendered Kustomize output land there: `edge/deploy__k8s__edge.yaml.conf:88` is `deploy/k8s/edge.yaml:88`. Render Helm there too: `helm template <chart> -f <values>`. `NOT-RENDERED`: apply the overlay's patches by hand and mark §3 `partial (unrendered)`.
3. Scanners already installed: [`references/scanners.md`](references/scanners.md) has each command and the ways it reads nothing and exits 0. Never install, pull or download one. **A scanner that read zero files is NOT-RUN.** Scanners miss much of this page, so the classes are read whatever they said.
4. A hit is a candidate. Read the enclosing block: the image, the port, the trigger, the auth. A scanner rule id alone is not a finding. Health checks, limits, replicas, versioning and log retention are `ops, out of scope`.

## Classes

### 1. Dockerfile
CWE-250/522/829. The **final** stage runs as root: `USER` missing, `root`, `0`, or set only in the builder (2a follows stages; `INHERIT-EXTERNAL` means read the base image's own user). High, lower if the pod sets `runAsNonRoot`. A secret in `ARG` or `ENV`, or `.env`, keys, `.npmrc` copied in, also through `COPY . .` with no `.dockerignore` line: critical. `curl … | sh`, `ADD https://`: high. Untagged base, or a build tool with no version: medium.
Fix: `USER` after the last `FROM`; `RUN --mount=type=secret`; base by digest. With the devops pack, `container-build-scan` and `release-security` cover the built image; without it say `built image: not scanned`.

### 2. Compose
CWE-668/1393. A database, cache, queue or admin port with no `127.0.0.1:` (Docker's rules come before the host firewall): high, critical with a default password. `privileged`, a mounted `docker.sock`: critical. Host network, pid or ipc; a literal or default password. A stack only developers run drops one level.

### 3. Kubernetes
CWE-250/269/312/668. Read the rendered output.
- **Pod power:** `privileged`, `hostPath`, host namespaces, `runAsUser: 0`, no `runAsNonRoot: true`, escalation, added capabilities, writable root.
- **Secrets:** a literal `value:`, a committed `kind: Secret` (base64 is not encryption).
- **Exposure:** LoadBalancer or NodePort on an internal service, a dashboard with no login, no NetworkPolicy.
- **RBAC:** `*`, `cluster-admin`.

Critical: privileged, `hostPath: /`, cluster-admin, an open admin page. High: secret in git, RBAC wildcard. Medium: the rest.

**Blast radius** (each medium; high when the report also holds a way in, named in both rows):
- 4j: image by tag, so whoever pushes the tag owns the next pull. Fix: digest.
- 4k, 4n: a NetworkPolicy rule with peers and no ports, ports and no peers, or a CIDR of /20 or wider. Fix: selector plus port.
- 4l: logs or metrics backend with auth off.
- 7f: one credential held by the public edge and the app, by Secret name or by the same datastore user in two runbook Secrets. Confirm the host. Fix: a separate store or a scoped user.
- 4m: migrations run as the runtime database role, which can then switch off row security; a backup job with the admin credential.

### 4. Terraform, CloudFormation, Pulumi
CWE-732/284/269/311. Public storage or `"Principal": "*"`; `0.0.0.0/0` to SSH, a database or admin port (80 and 443 on a public balancer are intended); a public database; `Action "*"`, `Resource "*"`, `NotAction`, owner or editor on an app identity; no encryption, TLS below 1.2; literal password; mutable registry tags (5g). `http_tokens = "optional"` is high, critical when `ssrf-scan` finds a user-supplied fetch there. **5h:** a DNS record to a third-party name nothing here declares can be claimed by a stranger: high.
Also: what the app writes under a "public" prefix, database dumps in the app's own bucket, an app key that can change bucket policy. **No IaC:** the runbook's commands (1g) are the plan.

### 5. CI workflows
Any CI file → [`ci-security-scan`](../ci-security-scan/SKILL.md), which rates it. Group 6 here is only its candidate list.

### 6. Edge config
CWE-22/306/942/319. nginx, Caddy, Apache, Traefik.
- **Critical:** `location /x` without a final slash over `alias /y/;` (`/x../` escapes); a proxy to an admin, metrics or management port with no auth; Caddy `admin 0.0.0.0`; Traefik `api.insecure`.
- **High:** TLS below 1.2 or weak ciphers; reflected origin with credentials; directory listing; ingress-nginx snippets allowed (anyone who creates an Ingress reads the controller's token); **a shared cache on a signed-in route** (7h) that does not vary or bypass on the auth header and cookie, or ignores `Set-Cookie` and `Cache-Control`. Settle it with two identities on one URL.
- **Medium:** no HSTS, or an `add_header` in a `location` that drops the server's headers; unlimited body; **client address behind a CDN** (7e): proxy and app must trust exactly the hops in front, or every per-IP limit keys on the CDN.
- **Low:** version shown.

### 7. Env files that ship
CWE-538. `.env` tracked by git or inside an image: critical. Real values in an example file: high. Served over HTTP → `data-exposure-scan`. The value → `secret-scan-method`, rotation first.

## Fix shape

```yaml
securityContext: { runAsNonRoot: true, allowPrivilegeEscalation: false, readOnlyRootFilesystem: true, capabilities: { drop: ["ALL"] } }
env: [{ name: DB_PASSWORD, valueFrom: { secretKeyRef: { name: db, key: password } } }]
```

## Never

Write into the repo (`gixy --fix`, `helm dependency update`), print or rotate a secret value, or touch a cluster. List every suppression comment with what it hides. The running edge is `/security-live-scan`'s. When the infrastructure pack is installed: `@k8s-reviewer`, `admission-policy`, `/audit-iam`, `tf-plan-review`, `network-exposure-audit`.

## Output

```
iac-scan — <repo>@<sha>
Tool ledger: trivy 0.74.0 RAN exit 0 · 7 targets · checkov NOT-INSTALLED (pipx install checkov)
1. deploy/nginx/site.conf:10   [report-with-fix]  critical
   §6 — location /static + alias /var/www/static/; → /static../app/.env leaves the root.
   Fix: location /static/ { alias /var/www/static/; }
Class coverage: §1 checked (9 hits → 3) · §4 N/A (no Terraform, CloudFormation, Pulumi) · … all seven
```

For a manifest add the field path. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
