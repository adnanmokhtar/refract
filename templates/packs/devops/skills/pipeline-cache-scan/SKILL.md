---
name: pipeline-cache-scan
description: "Use when asked why CI is slow, serves old dependencies or skips tests, or to review a CI cache. Finds cache keys that ignore the lockfile, architecture or runtime, installs skipped on a partial hit, image builds sharing one cache, affected runs with no base commit."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: pipeline-cache-scan

Deleting a cache may change how long a build takes, never what it produces. First ask **what the cache holds**. An installed tree (`node_modules`, `.venv`, `vendor/bundle`, `target/`) that a later step uses as it is can serve the wrong code. A download cache (`~/.npm`, the pnpm store, `~/.cache/pip`) behind a locked install only costs time.

A candidate is a finding when the cache changes what the job runs or which tests run, the event happens (a lockfile change, a runtime bump, an arm64 runner, a second image), and nothing covers it (the install still runs, the key names what it must).

## Run it

`bash scripts/pipeline-cache-scan.sh <root>` from this skill's folder. `0a`, `0b` files and graph codes, `1a`-`1c` keys and install guards per platform (`KEY-NO-LOCK`, `KEY-NO-ARCH`, `KEY-NO-RUNTIME`, `KEY-PER-RUN`), `2` image cache, `3` old PR runs and affected runs, `4` serial chains, `R` security's lines. Exit 2 from the graph is NOT-RUN.

Without Bash: in every CI file and composite action, follow each cache step to the step that uses what it restores, and ask the questions below.

## Classes

### 1. A key that serves the wrong tree
A key is written once and never updated, so what it leaves out is served for ever.
- No lockfile hash: GitHub `${{ runner.os }}-node`, GitLab `key: $CI_COMMIT_REF_SLUG` with no `files:`, CircleCI with no `{{ checksum }}`, a Bitbucket predefined cache.
- No architecture where x64 and arm64 runners share it, or no runtime version, over native code.
- `restore-keys` that bring back an installed tree from another lockfile.
- An install guard that is not `cache-hit != 'true'`: `cache-hit` is `'true'` only on an exact match, so `== 'false'` skips the install on a miss.

Fine: `setup-node` and `setup-python` caches; a tool cache keyed on its own config; the install always runs. V217. Medium, high when a release is built from it, low for a download cache.

### 2. Image layer cache
`cache-to: type=gha` without `mode=max` saves only the last stage, so a multi-stage build starts again. Several images without their own `scope=` overwrite each other. A key with the commit in it is new on every run and pushes out useful caches. `inline` with `mode=max` does not work. V217. Low to medium.

### 3. Old runs, and "affected" with no base
PR checks with no `concurrency` keep running after a new push. `nx affected`, `turbo --filter=...[origin/main]` or a changed-files step on a shallow clone (`fetch-depth: 1`) cannot see the base: what does the tool do then, run everything, fail, or run **nothing**? Nothing on a required test is high. Fine: `fetch-depth: 0` or an explicit fetch in **that** job. Cancelling a deploy is `deploy-safety-scan` §2. V218. Medium.

### 4. Slow by shape
Three or more jobs in a line that hand nothing over; GitLab stages with no `needs:`. A shared image, a warmed cache or a wanted order is a reason. Report only, with measured times when a token allows it, otherwise `UNREADABLE`. V219. Low.

## Prove it

In a sandbox repository: a pull request that bumps one dependency misses the key and installs, and with every cache deleted the build is still green. Image cache: the second run prints `CACHED` for every builder step. Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V217 to V219. Platform facts: [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md) C1, C6 to C8, C11. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 6, § 15, § 45, § 55, § 56. Never purge the user's caches.

A cache an outsider can write and a release reads is security's (`ci-security-scan` §5): list it, tagged when that pack is absent. Layer order in the Dockerfile is `container-build-scan` §3.

A high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

## Output

```
<file:line>  medium  §1 key  <what it holds, what the key leaves out, which step uses it, what goes wrong>. Fix: <the key or the install>. Proof: <graph row | V217 result>
unconfirmed: <file:line>  <the missing link, and how to settle it>
§1 1 found · §2 none · §3 1 found · §4 UNREADABLE · routed to security: <n> · not run: <lane, why>
```
