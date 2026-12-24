# Proof oracles: DevOps, releases

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the event (a failing command, a second push, a SIGTERM, N replicas starting) through the real pipeline, image or compose file. Tier **T** is a tool exit, **R** a sandbox run, **B** a built image or registry read, **A** a settings read, **S** a static trace, **L** a live rollout.

- Sandbox repos, scratch builds and `${TMPDIR}` only, never the user's branches, registries or clusters. Every `kubectl` or `helm` call passes `--kubeconfig=<scratch file>`.
- A settings read is read-only. A fix that needs a settings change prints the exact call for the user.
- Name the row of [`../ci-platform-semantics.md`](../ci-platform-semantics.md) the verdict rests on; prove a `[K?]` row in a sandbox first.
- Cross-job facts come from `ci-graph.py`; its exit 2 is NOT-RUN. A fix stays in its job: `ci-graph.py --diff-guard="$FIX_BASE" --allow-job=<file>:<job>`, and `--allow-workflow=<file>:<key>` for a workflow-level key (the `=` form only).

Settled questions: [`../precedents/devops.md`](../precedents/devops.md).

## Oracles

- **Settings read** (V215, V216, V220, V229): The `gh api` line shows the protection

## Class variants

### V220. Release ref movable: settings read (`release-integrity-scan` §1)

- tag-push and `release: published` workflows with no tag ruleset; releases not immutable; no `merge-base --is-ancestor` check of the tagged commit; bypass actors beyond the release bot
- pass: `gh api repos/{o}/{r}/rulesets` shows a tag rule and `…/releases/tags/<latest> --jq .immutable` is `true`

### V221. Version source split: release dry run (§2)

- **Proof**: One version string across all outputs
- `git describe --tags` vs `package.json` `.version` vs `Chart.yaml` `version` / `appVersion` vs the image tag vs `-ldflags -X …version`; `.changeset/pre.json`; a release-please manifest
- pass: `semantic-release --dry-run`, `changeset status`, `goreleaser check` or the project's release dry run prints one version across every output (declared independent versioning is precedents § 17)

### V222. Non-idempotent release: re-run idempotence (§3)

- publish verbs with no existence guard (`npm view <pkg>@<v>`, `--skip-existing`, `--skip-duplicate`, goreleaser `keep-existing`); `docker push :<semver>` to a mutable tag; a half-published multi-registry release
- pass: a second run against a sandbox registry (Verdaccio, `registry:2`, TestPyPI) is a no-op with the same digests

### V223. What ships is not what was tested: digest continuity (§4)

- a rebuild in the deploy or publish job; per-env build args (`--build-arg …ENV…=`); `NEXT_PUBLIC_`, `VITE_`, `REACT_APP_`, `EXPO_PUBLIC_` values per environment in a server image; per-env tags from one SHA; a checkout of a different ref in deploy
- **a scanned `load: true` image that is not the pushed image** (a second `push: true` build after the scan; `load: true` also drops attestations)
- pass: the digest recorded at build equals the scanned, pushed, staging and prod digests (`crane digest`; `kubectl get deploy -o jsonpath='{..image}'` with an isolated kubeconfig, or the platform API)

### V224. Verification verifies nothing: verify negative test (§5)

- `--certificate-identity-regexp '.*'`; an org-wide identity; a missing issuer; `--insecure-ignore-tlog`; verify by tag, not digest; `|| true` or audit-mode admission; `gh attestation verify --owner` with no `--signer-workflow`; cosign < 3.1.3 (`THR-SCANNER-FLOOR`); `sign` without `--recursive` on a multi-arch index; release assets with no checksums
- pass: an image signed by another workflow or ref is **rejected**, and every platform of the index verifies

### V225. Release automation misconfigured: release PR checks (§6)

- release-please, changesets or semantic-release opening the release PR with `secrets.GITHUB_TOKEN` (its PR triggers no workflow runs)
- pass: `gh pr checks <release PR>` shows the required checks ran on it

### V226. Rollback target not addressable: rollback resolve (§7)

- a registry lifecycle that keeps 1–3 images (`countMoreThan`); `delete-package-versions` / `delete-untagged`; `--history-max 0|1`; release-bundle `retention-days: 1`; rollback by a mutable tag (`revisionHistoryLimit` is infrastructure's)
- pass: `crane manifest <repo>@<N-1 digest>` resolves and `/rollback-deploy` R2 names that digest

### V242. Claimed-reproducible build differs: rebuild diff (§10)

- no `SOURCE_DATE_EPOCH` / `rewrite-timestamp=true`; an unpinned BuildKit; no snapshot repositories; a base by tag: only when the repo claims reproducible builds or SLSA L3
- pass: two builds of one commit give an empty `diffoci diff --semantic`
