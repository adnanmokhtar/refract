---
name: compose-scan
description: "Checks a Docker Compose stack and the script that runs it: services that start before their database, healthchecks that never pass, an override that reaches production, empty variables, lost data. Not the Dockerfile (container-build-scan)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: compose-scan

Read the stack **the way the host loads it**: for every command that runs it, write down the exact files, profiles and variables, and judge the merged result. Read-only.

**About 40 files or fewer: read every compose file, override, `.env.example`, deploy script and CI step that says `docker compose`, and put each class to each service of each set a server loads.** Larger: `bash <this skill's folder>/scripts/compose-scan.sh <root>`; the group number is the class. `0b` prints each command with its set (`DEFAULT(+override)`: the base **and** every override in that folder); `R` is security's. No engine: merge by hand (lists are joined, `command` is replaced, `!reset` clears).

A set only a developer loads drops one level for §1, §3 and §5; a set nothing loads is a note.

## Classes (the number is the §)

1. **Start order** (medium). A list-form `depends_on` and `service_started` wait for nothing. `service_healthy` on a service with no healthcheck stops `up` with an error; the image's own `HEALTHCHECK` counts. A one-shot needs `service_completed_successfully`. Safe: the app retries its connection. V241.
2. **Healthchecks that never pass** (medium, high when a server's stack waits on it). Is the command in **that** image (no `curl` in postgres, redis or slim)? Does it speak that service's protocol? `["CMD", "redis-cli ping"]` is one word and always fails; a plain string goes through the shell. Right port? `disable: true` under a gate is the same fault. An override can mend one set and not another. V238.
3. **Variables that render empty** (medium). `${TAG}` gives `image: api:` with only a warning, `"${PORT}:3000"` a random host port. Who sets it on **that** host: the shell, `.env`, `--env-file`? `env_file:` fills the container, not these. V241.
4. **What production really loads** (medium, high for a debugger or a source mount). `up` with no `-f` merges `compose.override.yaml`. Report it at the command and name what it brings. Also a profile no server command turns on, and `COMPOSE_FILE` on the host. V241.
5. **Images with no version** (medium): none, or `:latest`, in a set a server loads; an overlay can replace a pinned tag. V241.
6. **Data, scale, old keys** (high for lost data, medium for a failed scale). A database or durable queue with no named volume, or an overlay with `volumes: !reset []`, is empty after `down` and `up`. `container_name:` or a fixed host port with `replicas` above 1. `version:` and `links:` are a note. V241.
7. **Restart and stop** (low to medium). `restart: always` on a one-shot runs it for ever, and what waits for it never starts. No `restart:` on a server: down after a reboot. Compare `stop_grace_period` with the app's own drain (its server flag, its shutdown code, its longest job). V231, V241.

## Prove it

T: `docker compose -f <set> config -q`, `--variables`, `--services`, `--volumes`, `--images`. R: `docker compose -p cs-probe up -d --wait` in a scratch copy with made-up values, then `down -v`; `--wait` also exits 1 when a one-shot ends well with nothing depending on it. Never the host's `.env` or a real project name. [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps; settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 29, § 31, § 40, § 41, § 57, § 58.

Not here: open ports, passwords and `docker.sock` (security `iac-scan` §2), one migration run by N copies (`deploy-safety-scan` §1). No fix deletes a healthcheck, sets `required: false` on a real dependency, or stops a service from restarting.

## Output

One line per finding, one word per class, all seven, for each set a server loads:

```
<file:line>  high  §4 what production loads  <the command and its set, what arrives, when it hurts>. Fix: <the change>. Proof: <read | config output>
unconfirmed: <file:line>  <host value or image fact you could not read, and how to settle it>
§1 none · §2 2 found · … · §7 1 found · routed to security: <n> · not run: <set or lane, why>
```

A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
