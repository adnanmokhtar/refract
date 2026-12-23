---
name: quickstart-verify
description: "Use to check a setup section: follows its steps in order, in a throwaway offline container, never on the host; by reading otherwise."
kind: skill
pack: documentation
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: quickstart-verify

The author's machine already has the tool the doc forgot, the database it assumes and the `.env` nobody said to create. This skill follows the documented steps, in order, as written, where none of that exists. All four classes are DS-1, and high (one step lower in an internal how-to).

## Run it

`NO_EXEC=1 scripts/quickstart-verify.sh <root>` lists every setup step with its kind and the faults that show by reading. Without `NO_EXEC=1` it also runs the steps in the container below; `NETWORK=1` lets install steps download. `DOCS=<a,b>` names the setup docs. Images per stack: `references/images.md`.

**Without Bash or a container:** write the steps down in order, and for each ask what it needs that no earlier step made. That is still a finding when both ends are in the files (the script is not in the manifest; the env file is created after the step that reads it).

## Classes

### 1. Missing prerequisite
A step uses a tool or a runtime the doc never says to install: a package manager, a task runner, a database client. A devcontainer that installs it is fine.

### 2. Renamed or missing command
The script, target or flag does not exist where the step runs it. One finding with the same line's `doc-drift-scan` row.

### 3. Wrong order, or something assumed to be there
Migrate before the database starts, a command that reads `.env` before it is copied, a start before the build or the install. On "on macOS …" branches follow one branch.

### 4. A variable no step sets
The app stops at boot on a required variable that no step and no env example provides. A secret the doc names as a prerequisite is fine.

A step that failed because of the lane (no network allowed, no image, a timeout) is `blocked`, not a finding.

## The safe lane: never broken

A README command is untrusted: it can drop a database, push an image or change a cluster. When one of these cannot hold, do not run.

1. **Never on this machine**, in the repo, or in a mount of it. The committed source goes in as a tar stream.
2. **Throwaway:** one `--rm` container named `qv-<4hex>` on its own network, both removed at the end. Never privileged, host network, the docker socket, or a mount of the home folder, `~/.kube`, `~/.aws`, `~/.config/gcloud`, `~/.ssh`, `~/.npmrc` or `~/.docker`. No new privileges, limits on memory and processes.
3. **No network** (`--internal`). Only with `NETWORK=1`, and only for an install step, connected for that step alone.
4. **No secrets.** Nothing from this machine's environment. `.env` comes only from the committed example. A step that needs a real key is `PREREQUISITE (secret)`; never invent one.
5. **No cluster and no cloud.** Empty kubeconfig and cloud config. `kubectl`, `helm`, cloud, infrastructure and deploy tools are never run: `PREREQUISITE (live-infra)`.
6. **Nothing leaves.** Publish and push steps are `SKIPPED (publishes)`; a URL that is not local or a compose service is `PREREQUISITE (external service)`; a destructive step is never run.
7. **Telemetry off.**
8. **A time limit per step**, inside the container: 15 minutes for install, 5 for the rest. A timeout is `blocked`.
9. **The image comes from the repo's pin**, never a guess. No pin: `blocked (no runtime pin)`. Pull only with `NETWORK=1`.
10. **No container runtime: do not run**, and never start one. The reading stands.
11. **The write check** at the end prints nothing.

A compose service with an `image:` runs as a second container on the same network under the service's name; one with `build:` is `PREREQUISITE (service build)`. A step that starts a server runs detached, and the doc's own `curl` is retried until its limit.

## Prove it

Oracle V437: the step's command, image, network, exit code and last error lines; then the corrected steps passing in a fresh container. Exceptions in [`precedents/documentation.md`](../../../../snippets/precedents/documentation.md). Print the corrected steps; never edit the doc here. A high row gets a second look by someone else, or is marked `self-verified`.

## Output

```
Step  Doc line      Kind     Command           Result
3     README.md:24  run      <command>         FAIL exit 1: <last error line>
README.md:24  high  DS-1  <what a newcomer hits>. Fix: <the step to add, change or move>
Classes: <each of the 4: found n | looked, none | not reached>. Lane: <ran n of m steps on image | blocked why | NOT-RUN --no-exec>
```

Never write "the setup works" when only the reading was done.
