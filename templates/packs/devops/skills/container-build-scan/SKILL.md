---
name: container-build-scan
description: "Use when asked to review or check a Dockerfile, Containerfile, entrypoint or image before it ships. Finds images that build green and fail later: no SIGTERM, root user, healthcheck that never passes, unlocked install, wrong libc, stale base."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: container-build-scan

A Dockerfile that builds is not one that runs right. A heredoc with a failing first line, an `ARG` that expands empty and an install that rewrites the lockfile all exit 0. Judge the **stage that ships**: the last `FROM`, or the `target` its CI, compose or bake file names, with everything it inherits through `FROM <stage>`. Builder stages count only for build-time classes (§3 to §5, §7).

A candidate is a finding when the stage ships, the event happens (a rollout stops the container, a source edit rebuilds it, something waits on its health), nothing already handles it, and you can name both ends: the instruction, and who builds or runs it.

## Run it

`bash scripts/container-build-scan.sh <root>` from this skill's folder. Groups:

| Group | What it prints |
|---|---|
| 0a | every Dockerfile, ignore file, and who builds it with which context and target |
| 1a, 1b | the shipped user through the chain; workloads with `runAsNonRoot` and no `runAsUser` |
| 2-8 | facts by code: `PID1-*`, `HC-*`, `LAYER-ORDER`, `ARG-SCOPE`, `HEREDOC-NO-E`, `PIPE-NO-PIPEFAIL`, `LIBC-MISMATCH`, `GO-CGO`, `RESIDUE`, `BASE` |
| 2b, 3b, 4 | entrypoints with no `exec`; the ignore file each context uses; installs that do not enforce the lockfile |
| R | lines security owns: list them, do not grade them |
| 9, 10 | `docker build --check` and hadolint; reproducibility claims |

For another target run `awk -v T=<stage> -f "$SCAN/chain.awk" <file>`, and the same with `facts.awk`. `INHERIT-EXTERNAL` and `PID1-INHERITED` need the base's own config: `crane config <image>`.

Without Bash: read each Dockerfile whole with its entrypoint and ignore file, then the CI, compose and manifest lines that name it, and ask every question below.

## Classes

### 1. The user that ships
Follow `FROM <stage>` to the last `USER`. An `ARG` declared only before the first `FROM` expands empty in a stage, so `USER ${APP_USER}` is root. A named user under `runAsNonRoot: true` with no `runAsUser` stops the pod from starting: use a number. Root itself is security's finding; say it here when the author did not mean it. Fine: a base that already sets a user (nginx-unprivileged 101, distroless `:nonroot`). V235. Medium.

### 2. PID 1 and signals
Shell-form `CMD`, `npm`/`pnpm start`, `sh -c "a && b"`, or an entrypoint script whose last line does not `exec` keeps the shell as PID 1. SIGTERM never reaches the app, `docker stop` waits 10 s and kills it, and every rollout drops work in flight. Read every exit path of the script. Fine: `tini`, `docker run --init`, compose `init: true`, a shell-form single command on Alpine. The handler itself is `deploy-safety-scan` §5. V231. High for a server or a worker.

### 3. Layer order and the ignore file
A dependency install after `COPY . .` runs again on every source edit. Fine: manifests copied first, or `pnpm fetch` then an offline install. `<file>.dockerignore` beside the Dockerfile wins; otherwise only the one at the context root is read. The one that applies must leave out `.git`, `.env*` and `node_modules`. V236. Low to medium.

### 4. Lockfile not enforced in the build
`npm install`, `pnpm install` without `--frozen-lockfile`, `yarn` without `--immutable`, `uv sync` without `--locked`, `pip install -r` without hashes, `cargo build` without `--locked`. The image can hold versions nobody tested. CI's own `CI=true` does not reach `RUN`, and inside the stage it did not freeze pnpm 9. Fine: `npm ci`, the flag on a continued line, `enableImmutableInstalls` in the project's config. V236. Medium to high.

### 5. RUN that fails and passes
A heredoc with several commands and no `set -e`; a pipe whose first command fails with no `pipefail`; an `ARG` used in a stage that never declares it again; `cd` in its own `RUN`; a relative `WORKDIR`. Fine: `grep -q` as a condition. V237. Medium.

### 6. A healthcheck that can never pass
Three questions. Is its binary in the shipped base? (`curl` and `wget` are not in slim images; Alpine has busybox `wget`; distroless has no shell.) Is its port the one the app listens on (`PORT`, `EXPOSE`, the code)? Does the path exist in the app? It matters where compose `service_healthy`, Swarm or ECS waits on it; Kubernetes ignores it, so a missing one there is a nit. V238. Medium, high when it blocks a start.

### 7. Base, platform, libc
A runtime past end of life, or a different major from `.nvmrc`, `engines` or CI. `node_modules`, a virtualenv or a binary built on Alpine (musl) and copied to Debian (glibc), or the reverse; Go with CGO on, copied into `scratch` or Alpine. A constant `--platform` where nodes are mixed. A floating tag is fine when a bot bumps it (dependabot `docker`, Renovate) and that bot covers this folder. V239. Medium, high when the image cannot start.

### 8. What should not ship
Dev dependencies copied from a stage that never prunes, compilers or git in the final stage, `chown -R` after a copy (each byte stored twice). Fine: `npm ci --omit=dev`, `pnpm deploy --prod`, a generated client such as `node_modules/.prisma`, a tool the app runs. V240. Low to medium.

### 9. Build checks
Two `CMD` or `ENTRYPOINT` in one stage: only the last counts. `apt-get update` alone in a `RUN`: later installs read a stale index. Pinned apt versions are not needed. V237. Low to medium.

### 10. Reproducible, and size
Only when a document claims reproducible builds or SLSA level 3: then a tag base, no `SOURCE_DATE_EPOCH` or no `rewrite-timestamp` breaks the claim. Report it at the claim and name the Dockerfile. Size: only against a recorded baseline (`THR-IMAGE-GROWTH`). V242, V243.

## Tool lane and ledger

`docker build --check` needs the base to resolve: an error there hides every warning. hadolint `DL1000` means that file was not scanned. checkov: `checkov --framework dockerfile`; not installed prints NOT-INSTALLED. No daemon: `blocked (no docker)`. None of these is a pass.

## Prove it

Oracles by number: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps. Build under a scratch tag, never push, remove it after. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 29 to § 41. A high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). No fix may delete a healthcheck, add `USER root`, or silence a rule.

## Output

```
<Dockerfile:line>  high  §2 PID 1  <stage, base, what happens and when>. Fix: <the change>. Proof: <read | V231 result>
unconfirmed: <Dockerfile:line>  <the missing link, and the command that settles it>
§1 none · §2 1 found · … · §10 no claim · routed to security: <n> · not run: hadolint (<why>)
```

Every one of the ten classes gets a word. `Not run` is never `none`.
