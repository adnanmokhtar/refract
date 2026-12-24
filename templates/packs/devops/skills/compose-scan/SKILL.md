---
name: compose-scan
description: "Use when asked to review or check a Docker Compose stack, or the script that runs it on a server. Finds services that start before their database, healthchecks that never pass, an override that reaches production, empty variables, lost volumes, one-shots that loop."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: compose-scan

`docker compose config` accepting a file does not mean the stack starts right on the host. Read the stack **the way the host loads it**: find every command that runs it, write down the exact files, profiles and variables that command uses, and judge the merged result.

A candidate is a finding when a server loads that file set, the event happens (a cold start, a reboot, `down` then `up`, a scale, an unset variable), and nothing already handles it. A set only a developer loads drops one level for §1, §3 and §5; a set nothing loads is a note.

## Run it

`bash scripts/compose-scan.sh <root>` from this skill's folder. `0a` files, `0b` each command and the set it loads (`DEFAULT(+override)` means the base **and** every override in that folder), `0c` overrides, `0d` the compose engine, `1-7` rows per set, then the raw lines with their numbers. `R` is security's. With no engine the model lane prints NOT-RUN: merge by hand (lists are joined, `command` is replaced, `!reset` clears).

Without Bash: read every compose file, override, `.env.example`, deploy script and CI step that says `docker compose`; for each server command list its files, then ask every question below of each service.

## Classes

### 1. Start order
`depends_on: [db]` and `condition: service_started` wait for nothing: the app starts before the database accepts connections, or before a migration ends. `service_healthy` on a service with no healthcheck stops `up` with an error; the image's own `HEALTHCHECK` counts. A one-shot needs `service_completed_successfully`. Fine: the app retries with a delay. V241. Medium.

### 2. Healthchecks that never pass
Is the command in **that** image (no `curl` in postgres, redis or slim images)? Does it speak the service's protocol (HTTP to Postgres never works)? Is it split right (`["CMD", "redis-cli ping"]` is one word and always fails; a plain string goes through the shell)? Right port? Then who waits on it: everything behind `service_healthy` never starts. An override may replace a broken check in one set and not in another: judge each set. `disable: true` under a gate is the same fault. V238. Medium, high when a server's stack waits on it.

### 3. Variables that render empty
`${TAG}` unset gives `image: api:` and only a warning; `"${PORT}:3000"` unset gives a random host port; an empty URL boots the app with nothing. Who sets it on that host: the shell, `.env`, `--env-file`? `env_file:` fills the container, not these variables. Fine: `${TAG:?}` or `${PORT:-3000}`. V241. Medium.

### 4. What production really loads
`docker compose up` with no `-f` merges `compose.override.yaml`: the debug port, the source mount and the dev command arrive on the server. Report it at the command, and name what it brings in. Also: a service behind a profile no server command turns on; `COMPOSE_FILE` set on the host. Fine: an explicit `-f` list. V241. Medium, high for a debugger or a source mount on a server.

### 5. Images with no version
No tag, or `:latest`, in a file a server loads: two hosts run different databases, and a database major can change under its data. Check overlays too, since they replace a pinned tag. Fine: a version with a bot that bumps it, or a digest. V241. Medium.

### 6. Data, scale, old keys
A database or durable queue with no named volume loses its data on `down` and `up`; an overlay with `volumes: !reset []` does the same. `container_name:` or a fixed host port with `replicas` above 1: the second copy cannot start. `version:` and `links:` are obsolete (a note). Fine: Redis used only as a cache. V241. High for lost data, medium for a scale that fails.

### 7. Restart and stop
`restart: always` on a migration or another one-shot runs it for ever, and anything waiting for it to complete never starts. A long-running service with no `restart:` stays down after a reboot. `stop_grace_period` shorter than the app's own drain (its server flag, its shutdown code, its longest job) kills requests: compare the two numbers. V231, V241. Low to medium.

## Prove it

T: `docker compose -f <set> config -q`, `--variables`, `--services`, `--volumes`, `--images`. R: `docker compose -p cs-probe up -d --wait` in a scratch copy with made-up values, then `down -v`. `--wait` also exits 1 when a one-shot ends well with nothing depending on it. Never use the host's `.env` or a real project name. Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 29, § 31, § 40, § 41.

Not this skill: open ports, passwords and `docker.sock` (security `iac-scan` §2), the Dockerfile (`container-build-scan`), one migration run by N copies (`deploy-safety-scan` §1). If one line is both, report it once.

A high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). No fix may delete a healthcheck, set `required: false` on a real dependency, or stop a service from restarting.

## Output

```
<file:line>  high  §4 what production loads  <the command and its set, what arrives, when it hurts>. Fix: <the change>. Proof: <read | config output>
unconfirmed: <file:line>  <host value or image fact you could not read, and how to settle it>
§1 none · §2 2 found · … · §7 1 found · routed to security: <n> · not run: <set or lane, why>
```

Every one of the seven classes gets a word, for each set a server loads.
