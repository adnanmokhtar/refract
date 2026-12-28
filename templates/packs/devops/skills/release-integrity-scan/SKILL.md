---
name: release-integrity-scan
description: "Checks how releases are versioned, built, signed, published and rolled back: rebuilt images, movable tags, versions that disagree, re-runs that overwrite, signature checks that accept anything. Not signing one image (release-security)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: release-integrity-scan

Follow the artifact, not the file: what builds it, scans it, pushes it, deploys it, deletes it. One digest should come from a reviewed commit, be the one tested and scanned, carry one version everywhere, survive a re-run, and leave the one before it in place. Read-only.

**About 40 files or fewer: read every release workflow, publish or ship script, release config, version source, cleanup rule and rollback script whole, and list every producer of each artifact.** Larger: `bash <this skill's folder>/scripts/release-integrity-scan.sh <root>`; the group number is the class. `0c` prints one row per build, scan and push, then a `JOB` row with flags; `PUSH-VIA-OUTPUTS` is a publish the job graph does not count.

A finding names both ends: the scan and the second build, the check and the signer it accepts, the cleanup and the rollback that needs the old version.

## Classes (the number is the §)

1. **Anyone can publish** (high): publishing on a `v*` tag or a published release, with no tag rule, no immutable release and no check that the commit is on the default branch. V220.
2. **Versions that disagree** (medium). Per release unit: `package.json`, the chart's `appVersion`, the release tool's manifest, image tags in manifests and compose, a version built into the binary, the changelog's head. Changesets left in `pre` mode after a beta. Safe: independent versions the config declares; a chart's own `version`. V221.
3. **A second run changes the release** (medium; high when that tag deploys). `npm publish` with no existence check fails **after** the tag and the image went out. `docker push repo:<version>` puts a new digest under an old version. **Two producers of one tag** (CI and a local ship script, two workflows): the last one wins. Safe: `npm view … || npm publish`, `--skip-existing`, `changeset publish`, a registry that refuses overwrites. V222.
4. **What ships is not what was tested** (high, critical on production). V223.
   - The scan reads a `load: true` image, then a second build is pushed.
   - The deploy job builds its own image, or each environment gets its own build.
   - The scan or the deploy uses a tag another push can move, and no digest is handed over.

   Safe: a `docker push` of the very image that was scanned; a static site built per environment by design.
5. **A check that accepts anything** (high; no check anywhere is medium). `--certificate-identity-regexp '.*'`, no issuer, `gh attestation verify --owner` alone, a tag in place of a digest, `|| true`, `--insecure-ignore-tlog`: a valid signature proves only that some workflow signed, so pin the workflow **and** the ref. Tools below `THR-SCANNER-FLOOR` (cosign 3.1.3) or not pinned by digest; an SBOM attached but not attested; downloads with no checksum; an index signed without `--recursive`. V224.
6. **The release PR runs no checks** (medium): a pull request opened with `GITHUB_TOKEN` starts no workflow (release-please, changesets). Safe: an app token. V225.
7. **Nothing to roll back to** (high). A cleanup that keeps one version or deletes untagged digests, `countNumber: 1`, `--history-max 1`, a rollback script that deploys a tag. Do the arithmetic: builds a day against builds kept. V226.

## Prove it

Reads only: `crane digest`, `crane manifest`, dry runs of the release tool, `gh api` with the user's word. The wrong-signer test runs through [`release-security`](../release-security/SKILL.md) in a sandbox. No registry access is `blocked (registry)`, a 403 is `UNREADABLE`. Never push, tag or delete. [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V220 to V226; settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 17 to § 21, § 41.

Not here: a long-lived publish token or a tag moved as an attack (security), a publish not held by tests (`pipeline-integrity-scan` §4), enforcement in the cluster (`admission-policy`). Without the owner, list the row tagged `<class> (owner pack <x> not installed)`. A tag pattern, a token type or a cleanup rule is changed only on the user's word.

## Output

One line per finding, one word per class, all seven:

```
<file:line>  critical  §4 shipped is not tested  <the build scanned, the build pushed, what deploys>. Fix: <the change>. Proof: <read | V223 digests>
unconfirmed: <file:line>  <the missing link, and the command>
§1 UNREADABLE · §2 1 found · §3 none · … · §7 1 found · not run: <lane, why>
```

A critical or high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
