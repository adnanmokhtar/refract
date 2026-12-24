---
name: release-security
description: "Use when asked to scan, sign or verify a built container image, or to add that step to a release job. Scans the digest, makes the SBOM, signs, attests, and proves the check refuses a wrong signer. Read-only in an audit."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: release-security

Five jobs stand between a built image and a deploy: scan it, list its contents (SBOM), sign it, attest where it came from, and check all that before it runs. This skill runs them. `release-integrity-scan` finds the ones a repository lacks.

- **CI mode**: written into the release job by `/dockerize` and `/add-ci`. Signing and pushing happen here only.
- **Audit mode**: given a digest that already exists. Reads only; never signs, attests, tags, pushes or deletes.

## Tools first (`THR-SCANNER-FLOOR`)

| Tool | Floor and pin | Read with |
|---|---|---|
| cosign | 3.1.3 or later (earlier ones have a verification bypass, GHSA-fx35-mq7g-6g98) | `cosign version` |
| trivy | version **and** digest; its action pinned by SHA (its tags were moved to a credential stealer in 2026-03) | `trivy --version` |
| syft, grype | version and digest | `syft version` |

Below the floor or missing: every row that needs it is `NOT-RUN (<why>)`, never a pass. Prefer keyless signing: there is no key to leak.

## Steps

0. **Work on `<repo>@<digest>`**, never a tag. In CI that is `steps.build.outputs.digest` of the one build that pushes.
1. **Scan before anyone can pull it**, or make the deploy wait for the scan of the pushed digest. Never scan a `load: true` image and push a second build.
   ```bash
   trivy image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 <repo>@<digest>
   ```
   A pass means "nothing *fixable*": say so. Rank by CVSS with EPSS and CISA KEV.
2. **SBOM**, attested, every layer. `cosign attach sbom` is deprecated and unsigned.
   ```bash
   syft scan <repo>@<digest> --scope all-layers -o cyclonedx-json=sbom.cdx.json
   cosign attest --yes --type cyclonedx --predicate sbom.cdx.json <repo>@<digest>
   ```
3. **Sign**, every platform too: `cosign sign --yes --recursive <repo>@<digest>`.
4. **Provenance**: `actions/attest` v4, or `cosign attest --type slsaprovenance1`. `mode=max` publishes build-argument values: a secret passed that way leaks, use `--mount=type=secret`.
5. **Check by exact signer, and prove it refuses another.**
   ```bash
   cosign verify --certificate-identity 'https://github.com/<o>/<r>/.github/workflows/<release>.yml@refs/heads/main' \
     --certificate-oidc-issuer https://token.actions.githubusercontent.com <repo>@<digest>
   gh attestation verify oci://<repo>@<digest> --repo <o>/<r> \
     --signer-workflow <o>/<r>/.github/workflows/<release>.yml --source-ref refs/heads/main --deny-self-hosted-runners
   ```
   A valid signature only proves that some workflow signed. Then, in a sandbox repository and a scratch registry, sign an image from another workflow: the same check must fail (V224).
6. **One digest** (V223): scanned, signed, pushed and running are equal.

The cluster enforces it through `admission-policy` with the same signer. A signer on cosign 3 with a checker that cannot read its bundles blocks every deploy, or in audit mode passes everything: upgrade both together.

## What the caller gets

`release-integrity-scan` §5 passes the digest, the expected signer and issuer, and the platforms. Return exactly these rows, each with its command and exit code, or `NOT-RUN (<reason>)`:

```
FLOOR    cosign=3.1.3 trivy=<version>@sha256:… syft=<version>
SCAN     <repo>@<digest> result=PASS|FAIL(n CRITICAL, m HIGH) mode=ignore-unfixed|all
SBOM     attested|attached|none  scope=all-layers|squashed
SIGN     signed=yes|no  platforms=<k>/<n> signed
VERIFY+  identity=<exact> issuer=<url>  result=pass|fail
VERIFY-  signer=<other workflow or ref>  result=REJECTED|ACCEPTED
DIGEST   built=<d> scanned=<d> pushed=<d> deployed=<d>  equal=yes|no
```

`ACCEPTED` on `VERIFY-` means the check checks nothing. Then one line: `Verdict: PASS | BLOCK`, with each CVE id, package, fixed version and image digest.

## Never

- Sign an image that failed its scan, or pass one with an unfixed critical and no written, named acceptance.
- Say "signed" or "verified" when no check ran with an exact signer and issuer.
- Report app dependencies from the lockfile here: that is `deps-audit`.
- Test on the user's own registry.

Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 19, § 21, § 41. Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps.
