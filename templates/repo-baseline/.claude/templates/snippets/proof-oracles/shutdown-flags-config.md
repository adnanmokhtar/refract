# Proof oracles: DevOps, shutdown, flags and declared config

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a SIGTERM, N replicas starting) through the real pipeline, image or compose file. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Stop timing

```bash
docker run -d --name t <img>; sleep 3; docker exec t cat /proc/1/cmdline | tr '\0' ' '
s=$(date +%s); docker stop -t 10 t; e=$(( $(date +%s) - s )); docker inspect -f '{{.State.ExitCode}}' t
```

PASS iff `e` < 10 and the exit code is not 137. On node:22 the exec
form with a handler stops in 0.1–0.2 s; exec form with no handler, a dash `sh -c`, `npm start` on
bookworm-slim and an entrypoint script without `exec` all take ~10–12.7 s and exit 137; alpine's ash
tail-execs a single command (precedents § 35). The in-flight half: start a slow request, send
`docker stop`, and assert it returns 2xx.

## Class variants

### V231. Shutdown chain, code and image: stop timing (`deploy-safety-scan` §5; `container-build-scan` §2; `compose-scan` §7)

- shell-form CMD or ENTRYPOINT on a dash/bash base; `["sh","-c",…]` without `exec`; npm, yarn, pnpm or bun as PID 1; an entrypoint script whose exit paths do not `exec "$@"`; `su` / `sudo` privilege drop; no handler while PID 1 and no `tini` / `--init` / `init: true`; NestJS without `enableShutdownHooks()`; a drain longer than `THR-SHUTDOWN-GRACE`; compose `stop_grace_period` under the drain
- pass: `docker stop -t 10` returns in under 10 s with an exit other than 137 on the real base, and an in-flight request completes (manifest timing, `preStop` and grace are infrastructure's)

### V233. Flag safety: provider-error default (`progressive-delivery` §4, §8, §9)

- an unsafe default on provider outage (`getBooleanValue(…, true)` on a risky path); a build-time flag (`NEXT_PUBLIC_FLAG_*`) that cannot be flipped; no kill switch on a risky path
- an undeclared key: the SDK reads a key no registry declares (`progressive-delivery` §1 orphan), so every evaluation returns the code default forever: the provider-error path is the only path
- pass: a unit test with a failing provider gets the safe default, and the kill switch flips without a deploy

### V234. Config read but not declared; per-env runtime drift: declared-keys boot (`deploy-safety-scan` §6)

- `process.env.X`, `import.meta.env`, `os.environ`, `os.Getenv`, `ENV.fetch`, `System.getenv`, `env::var` read at request time with no default and absent from prod's declared set (`.env.example`, compose, the **rendered** `env:` / `envFrom` / `configMapGenerator`, Helm values per env); `.nvmrc` / `engines` / `FROM node:` differing per environment
- pass: the artifact boots with only the declared prod keys (`env -i <keys> node dist/main.js`) and readiness passes, or the config validator names the missing variable; the runtime version is equal across environments
