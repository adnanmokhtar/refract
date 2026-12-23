---
name: release-integrity-scan
description: "Use when asked to review or check how releases are versioned, built, signed, published or rolled back. Finds images rebuilt after the scan, tags anyone can move, versions that disagree, re-runs that overwrite a release, signature checks that accept anything, a deleted previous version."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: release-integrity-scan

A release is a promise about one artifact: this digest came from a reviewed commit, was tested and scanned, carries one version everywhere, cannot be changed by a re-run, and the one before it is still there. Follow the artifact, not the file: what builds it, what scans it, what pushes it, what deploys it, what deletes it.

A candidate is a finding when the unit publishes something a deploy or a user pulls, the event happens (a re-run, a second producer, a tag push, a cleanup), nothing already handles it (a tag rule, an existence check, a digest handed over), and both ends are named: the scan and the second build, the check and the signer it accepts, the cleanup and the rollback that needs the old version.

## Run it

`bash scripts/release-integrity-scan.sh <root>` from this skill's folder. `0b` job graph; `0c` one row per build, scan and push step, then a `JOB` row with flags (`REBUILD-AFTER-SCAN`, `SCAN-BY-TAG`, `BUILD-IN-DEPLOY`, `NO-DIGEST-HANDOFF`, `PUSH-VIA-OUTPUTS`, which the graph does not count as a publish); `1a`, `1b` triggers and files with no ancestry check; `2` every version source; `3a`-`3c` every producer, guards, version-tag pushes; `4a`-`4c` build inputs, digests, scans; `5a`-`5e` signing and checks (`identity=REGEXP`, `issuer=NO`, `MASKED`, `scope=OWNER-ONLY`); `6` release bots; `7a`, `7b` cleanup and rollback.

Without Bash: read every release workflow, publish or ship script, release config, manifest version, cleanup rule and rollback script, list every producer of each artifact, then ask every question below.

## Classes

### 1. Anyone can publish
Publishing on a `v*` tag or a published release, with no tag rule, no immutable release and no check that the commit is on the default branch. V220. High.

### 2. Versions that disagree
Compare `package.json`, the chart's `appVersion`, the release tool's manifest, image tags in manifests and compose, a version built into the binary, and the changelog's head, per release unit. Changesets left in `pre` mode after a beta. Fine: independent versions the config declares; a chart's own `version`. V221. Medium.

### 3. A second run changes the release
`npm publish` with no existence check fails after the tag and the image already went out. `docker push repo:<version>` puts a new digest under an old version. **Two producers of one tag** (CI and a local ship script, two workflows): the last one wins. Fine: `npm view … || npm publish`, `--skip-existing`, `changeset publish`, a registry that refuses overwrites. V222. Medium, high when that tag is what deploys.

### 4. What ships is not what was tested
- The scan reads a `load: true` image, then a second build is pushed.
- The deploy job builds its own image, or each environment gets its own build.
- The scan or the deploy uses a tag another push can move, and no digest is handed over.

Fine: one build, its digest scanned, signed and deployed; a `docker push` of the very image that was scanned; a static site built per environment by design. V223. High, critical on production.

### 5. A check that accepts anything
`--certificate-identity-regexp '.*'`, no issuer, `gh attestation verify --owner` alone, a tag in place of a digest, `|| true`, `--insecure-ignore-tlog`. A valid signature proves only that some workflow signed: pin the workflow **and** the ref. Tools below `THR-SCANNER-FLOOR` (cosign 3.1.3) or not pinned by digest. An SBOM attached but not attested; provenance turned off; downloads with no checksum; an index signed without `--recursive`. No check anywhere is medium. V224. High.

### 6. The release PR runs no checks
release-please or changesets with `GITHUB_TOKEN`, or no token at all: a pull request that token opens starts no workflow. Fine: an app token. V225. Medium.

### 7. Nothing to roll back to
A cleanup that keeps one version, deletes untagged digests, or a registry rule with `countNumber: 1`; `--history-max 1`; a rollback script that deploys a tag. Do the arithmetic: how many builds a day against how many are kept? V226. High.

## Prove it

Reads only: `crane digest`, `crane manifest`, dry runs of the release tool, `gh api` with the user's word. The signature test, with a wrong signer that must be refused, runs through [`release-security`](../release-security/SKILL.md) in a sandbox. No registry access is `blocked (registry)`, a 403 is `UNREADABLE`. Never push, tag or delete. Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V220 to V226. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 17 to § 21, § 41.

Not this skill: a long-lived publish token or a tag moved as an attack (security), a publish not held by tests (`pipeline-integrity-scan` §4), enforcement in the cluster (`admission-policy`). Without the owner, list the row tagged `<class> (owner pack <x> not installed)`.

A critical or high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). A tag pattern, a token type or a cleanup rule is changed only on the user's word.

## Output

```
<file:line>  critical  §4 shipped is not tested  <the build scanned, the build pushed, what deploys>. Fix: <the change>. Proof: <read | V223 digests>
unconfirmed: <file:line>  <the missing link, and the command>
§1 UNREADABLE · §2 1 found · §3 none · … · §7 1 found · not run: <lane, why>
```
