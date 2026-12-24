---
description: Generate a production-ready Dockerfile, .dockerignore, and optional compose for local dev.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /dockerize

An image that builds the same twice, runs as a non-root user, answers a health check and stops cleanly. Not for a target that takes no image (a zip function, Workers).

## Phase 1: Read

- `CLAUDE.md`, `.env.example`, `ai/stack.md`, the lockfile (it names the package manager), any Dockerfile already there.
- `$PORT` and `$HEALTH_PATH` from the app's own code. Ask once if they, or the needed environment variables, cannot be found.

## Phase 2: Decide

Ask `@devops-architect` for the base image and user when the answer is not plain.

**Base image.** The runtime's current long-term version, or the one the project pins (`.nvmrc`, `go.mod`). Look at the vendor's schedule; do not copy a version from a document. No `:latest`. An end-of-life base is a blocker even when pinned.

**Three questions behind most images that build and then die:**

1. Is anything generated at install time from a project file (a Prisma client, protobuf or GraphQL code)? Copy that file **before** the install, and run the generator as its own step.
2. Same C library in both stages? Alpine is musl, Debian and slim are glibc. Native addons, wheels, CGO and ORM engines built on one do not load on the other.
3. Does removing dev dependencies also remove generated output? Copy that output across by name and check it is in the final image.

None of these: say so in one line.

## Phase 3: Write

`@platform-engineer` writes the files, once, with a [brief](../../../snippets/delegation-brief.md). Later findings go back to it. Not installed: print `HANDOFF UNROUTED (devops not installed) — @platform-engineer; written by the main session` and write them yourself.

- **Build stage**: manifests, lockfile and generator inputs first, a frozen install with a cache mount, generate, build.
- **Final stage**: small base, only what runs, a numeric `USER 10001`, `EXPOSE`, a `HEALTHCHECK` whose program is in the image, exec-form `CMD` (or an entrypoint ending in `exec "$@"`).
- **`.dockerignore`**: `.git`, dependency folders, `.env*`, build output, logs, tests.
- Secrets at build time through `--mount=type=secret`, never `ARG`.
- A database or Redis and no compose file: a `docker-compose.yml` for local use only.

## Phase 4: Prove

1. `container-build-scan` on the Dockerfile. Any finding stops here.
2. Build and start it, named, and poll. An app that needs variables or a database to boot also gets `--env-file <a local file>` and `--network <the compose network>` on the `docker run`; without them it exits and the smoke fails for the wrong reason:

   ```bash
   docker build -t app:test . && docker run -d --name app-smoke -p "$PORT:$PORT" app:test
   ok=0; for _ in $(seq 1 30); do curl -fsS -o /dev/null "http://localhost:$PORT$HEALTH_PATH" && { ok=1; break; }; sleep 1; done
   [ "$ok" = 1 ] || { docker logs --tail 50 app-smoke; docker rm -f app-smoke; exit 1; }
   docker exec app-smoke id                        # not root
   docker exec app-smoke <the healthcheck command> # exec, not run: run would replace the server
   docker exec app-smoke cat /proc/1/cmdline | tr '\0' ' '; echo
   s=$(date +%s); docker stop -t 10 app-smoke; e=$(( $(date +%s) - s ))
   echo "stop: ${e}s exit=$(docker inspect -f '{{.State.ExitCode}}' app-smoke)"; docker rm -f app-smoke
   ```

   **The stop must take under 10 s and not exit 137** (V231). Otherwise the signal never reached the app: shell-form `CMD`, `npm` as process 1, an entrypoint without `exec`, or no handler in the app. Fix it now.
3. Size: `docker image inspect --format '{{.Size}}'` and `docker history`. Build layers in the final stage are always a fault. Otherwise compare with the recorded size (`THR-IMAGE-GROWTH`), not with a fixed number.
4. In CI, `release-security` scans, signs and attests the built image.

No Docker here: say `not built, not run`; never report a pass.

## Phase 5: Record

`ai/runbooks/docker.md`: build commands, the size (**the baseline later runs compare with**), the stop time, how to upgrade the base. One line in `ai/status.md` and `ai/dynamic/changelog.md`. A forced change of C library gets a decision record.

## Output

```
Files:   Dockerfile (two stages, non-root 10001, healthcheck) · .dockerignore · docker-compose.yml (local)
Scan:    container-build-scan 0 findings
Smoke:   200 from /healthz on 3000 in 4.2s · user 10001 · healthcheck passes inside
Stop:    0.2s, exit 0 (process 1: node)
Image:   app:test 142 MB (baseline recorded)
```
