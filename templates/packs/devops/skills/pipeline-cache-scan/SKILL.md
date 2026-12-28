---
name: pipeline-cache-scan
description: "Checks CI caches, or why CI is slow or serves old dependencies: keys that ignore lockfile, architecture or runtime, installs skipped on a partial hit, images sharing one cache, affected runs with no base. Not cache poisoning (ci-security-scan)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: pipeline-cache-scan

Deleting a cache may change how long a build takes, never what it produces. Ask first **what it holds**: an installed tree (`node_modules`, `.venv`, `vendor/bundle`, `target/`) can serve the wrong code; a download cache behind a locked install costs only time. Read-only.

**About 40 files or fewer: read every CI file and composite action, and follow each cache step to the step that uses what it restores.** Larger: `bash <this skill's folder>/scripts/pipeline-cache-scan.sh <root>`; the group number is the class, `R` is security's. Exit 2 from the graph is NOT-RUN.

## Classes (the number is the §)

1. **A key that serves the wrong tree** (medium; high when a release is built from it; low for a download cache). A key is written once and never updated, so what it leaves out is served for ever. V217.
   - No lockfile hash: `${{ runner.os }}-node`, GitLab `key: $CI_COMMIT_REF_SLUG` with no `files:`, CircleCI with no `{{ checksum }}`, a Bitbucket predefined cache.
   - No architecture where x64 and arm64 share it, no runtime version, over native code. `restore-keys` bringing back a tree from another lockfile.
   - An install guard other than `cache-hit != 'true'`: `== 'false'` skips the install on a miss.

   Safe: `setup-node` and `setup-python` caches, a tool cache keyed on its own config, an install that always runs.
2. **Image layer cache** (low to medium). `type=gha` without `mode=max` saves only the last stage; several images without their own `scope=` overwrite each other; a key with the commit is new each run and pushes out useful caches; `inline` has no `max`. V217.
3. **Old runs, and "affected" with no base** (medium). PR checks with no `concurrency`. `nx affected`, `turbo --filter=...[origin/main]` or a changed-files step on a shallow clone: does the tool then run everything, fail, or run **nothing**? Nothing on a required test is high. The fetch must be in **that** job. Cancelling a deploy is `deploy-safety-scan` §2. V218.
4. **Slow by shape** (low): three or more jobs in a line that hand nothing over; GitLab stages with no `needs:`. Report only, with measured times, otherwise `UNREADABLE`. V219.

## Prove it

In a sandbox repository a pull request that bumps one dependency misses the key and installs, and with every cache deleted the build is still green. Never purge the user's caches. [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V217 to V219; platform facts: [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md) C1, C6 to C11; settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 6, § 15, § 45, § 55, § 56.

Not here: a cache an outsider can write and a release reads (security `ci-security-scan` §5; list it, tagged when that pack is absent), layer order (`container-build-scan` §3).

## Output

```
<file:line>  medium  §1 key  <what it holds, what the key leaves out, which step uses it, what goes wrong>. Fix: <the key or the install>. Proof: <graph row | V217 result>
unconfirmed: <file:line>  <the missing link, and how to settle it>
§1 1 found · §2 none · §3 1 found · §4 UNREADABLE · routed to security: <n> · not run: <lane, why>
```

A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
