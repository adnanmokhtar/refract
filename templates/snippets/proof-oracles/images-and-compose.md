# Proof oracles: DevOps, images and compose

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a SIGTERM, N replicas starting) through the real pipeline, image or compose file. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Class variants

### V235. Effective user wrong: image-config user (`container-build-scan` §1)

- no USER; `root`, `0`, `root:root` and **`0:0`** in the final stage; USER only in a builder stage; `USER ${ARG}` defaulting to root or empty; a base that sets non-root followed by `USER root` never switched back
- **inheritance:** `FROM base AS final` inherits the `USER 10001` of stage `base` (not root), and inherits root from a root stage; an external base with no USER (`INHERIT-EXTERNAL`, settled by `crane config`)
- `--target` or compose `build.target` selecting a non-final stage; a named USER under `runAsNonRoot: true` without `runAsUser` (the kubelet refuses the pod)
- pass: `docker image inspect -f '{{.Config.User}}'` is non-empty, not `root`/`0`/`0:*`, numeric where `runAsNonRoot` applies; container-structure-test `metadataTest.user` passes; a `runAsNonRoot` server dry run admits the pod (isolated kubeconfig)

### V236. Layer order and lockfile: layer and lock probes (§3, §4)

- `COPY . .` before the dependency install; `npm install`; `pnpm install` without `--frozen-lockfile`; yarn without `--frozen-lockfile` / `--immutable`; `pip install` without hashes or constraints; `uv sync` without `--locked` / `--frozen`; cargo without `--locked`; `bundle install` without frozen: CI auto-freeze does not reach inside `docker build`
- pass: touching one source file leaves the install layer `CACHED`; a lockfile mutated by one version makes the build fail

### V237. RUN correctness and the build-check lane: build-check lane (§5, §9)

- a `RUN <<` heredoc without `set -e`; `RUN cd`; a relative `WORKDIR`; an `ARG` used after `FROM` without redeclaration; a pipe in `RUN` without `SHELL ["/bin/bash","-o","pipefail","-c"]`; duplicate CMD; package hygiene
- pass: `docker build --check` with `# check=error=true` and hadolint v2.15.1 `--failure-threshold warning` report 0 kept rule ids, and a seeded failing line inside the heredoc fails the build

### V238. HEALTHCHECK broken: health status (§6; `compose-scan` §2)

- `curl` or `wget` absent from the final base; a wrong port or path against `$PORT` / the app's `listen(`; no `--start-period`; compose `healthcheck.test` with a missing binary or `CMD` vs `CMD-SHELL` confusion
- pass: `docker inspect -f '{{.State.Health.Status}}'` is `healthy` within start-period + interval × retries (a k8s-only image is precedents § 29)

### V239. Base, platform and libc: per-platform smoke (§7)

- an EOL base; `FROM --platform=<constant>`; Go without `TARGETOS` / `TARGETARCH`; a `$BUILDPLATFORM` builder producing native artefacts; musl builder → glibc runtime with native or generated code; a single-arch publish to a mixed cluster
- pass: `docker run --platform linux/<arch> <img> <smoke>` succeeds per published platform, and `docker buildx imagetools inspect` lists them

### V240. Builder residue and runtime content: structure test (§8)

- `COPY --from=<builder> … node_modules` without a prod prune; dev tooling in the final stage; a writable root; ownership without `--chown` (a `VOLUME` followed by a write is not a variant: BuildKit keeps the write, measured 2026-10-10, precedents § 54)
- pass: container-structure-test file and command tests (`--platform` set) show no dev dependency or build tool in the runtime image

### V241. Compose reliability: compose config / wait (`compose-scan` §1, §3–§7)

- `depends_on` short form or `condition: service_started` on a service with no healthcheck; `${VAR}` without `:-` / `:?` in `image:`, `ports:` or credentials; an override file auto-merged on a prod host; `image:` untagged or `:latest`; top-level `version:`, `links:`, `container_name:` on a scaled service; `restart: always` on a one-shot migrator
- pass: `docker compose config` on the prod invocation prints no warning and `docker compose up -d --wait` exits 0 on the **long-running** services of the host set. `--wait` exits 1 when any selected service exits, even a one-shot (a migrator) exiting 0, so select the long-running services by name, or make the one-shot a `service_completed_successfully` dependency of them, which `--wait` then passes (measured 2026-10-10, Compose v5.1.4)

### V243. Image bloat regression: size vs baseline (§10)

- growth with no dependency change; builder residue (V240) as the usual cause
- pass: `dive` / the image size stays within `THR-IMAGE-GROWTH` of the baseline `/dockerize` Phase 7 recorded
