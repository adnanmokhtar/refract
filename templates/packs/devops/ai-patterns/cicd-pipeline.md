---
name: cicd-pipeline
description: "Pattern: CI/CD Pipeline"
kind: ai-pattern
pack: devops
---

# Pattern: CI/CD Pipeline

> **Hard rule.** Lint, typecheck, test, build, scan, then deploy: each step stops the next. One artifact goes all the way, by digest. Production needs approval. Cloud login is OIDC or a secret manager; no long-lived keys in workflow files.

**Use it** when code ships to an environment people reach and several people merge. **Not** for a library published on a tag (a release pipeline), a local tool, or a prototype that recorded "no CI".

**Before claiming it is there, cite it:** the workflow line of each gate, the cloud trust policy before a deploy job, the scan step with a non-zero exit, the reviewers on the production environment. "We have CI" with no path is not an answer.

## Versions are looked up, never copied

The versions below were right when written and are old when you read them.

- `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name`, for each action.
- In a job with a write permission, an identity token, an environment or a secret: pin the full commit, version in a comment, bumped by Dependabot or Renovate. Elsewhere a major tag is fine. Never a branch.
- `ubuntu-latest` moves too. Pin `ubuntu-<version>` when the build must be repeatable.

## Example (GitHub Actions, Node)

Four things here are easy to get wrong: the image is built **once**, and the scanned digest is the one deployed; only pull request runs cancel, each deploy has its own group; the privileged job pins commits; no checkout leaves a credential behind. `python3 .claude/scripts/ci-graph.py . --check=pin-priv,deploy-concurrency` prints nothing for it.

```yaml
name: CI
on:
  push: { branches: [main] }
  pull_request:

permissions:
  contents: read          # narrowest default; each job widens only what it needs

# Cancel a superseded PR run, never a run on main: on main the run deploys, and a cancel there
# kills a deploy mid-apply. Each deploy job also takes its own environment-keyed group below.
concurrency:
  group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}

jobs:
  quality:
    runs-on: ubuntu-latest        # this label moves: § Versions are looked up
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false  # nothing below pushes with git; keep the token out of .git/config
      - uses: pnpm/action-setup@v6
      - uses: actions/setup-node@v7
        with:
          node-version-file: .nvmrc   # the repo declares the version, not this file
          cache: 'pnpm'
      - run: pnpm install --frozen-lockfile
      - run: pnpm run lint
      - run: pnpm run typecheck
      - run: pnpm run test --coverage   # pnpm hands a `--` on to the runner, which then drops the flag
      - uses: codecov/codecov-action@v7

  build-scan-publish:
    needs: quality
    runs-on: ubuntu-latest
    timeout-minutes: 20
    permissions:
      contents: read
      packages: write     # REQUIRED to push to ghcr.io with GITHUB_TOKEN — omit it and the push 403s
      id-token: write     # OIDC: keyless cosign signing + cloud auth, no long-lived keys
    outputs:
      digest: ${{ steps.push.outputs.digest }}
    # Every `uses:` in this job is pinned to a full commit SHA: it holds a write token and an OIDC
    # identity, and a moved tag runs someone else's code with both (trivy-action's tags were
    # force-moved in 2026-03). Resolve each SHA with `gh api repos/<o>/<r>/commits/<tag> --jq .sha`;
    # Dependabot's `github-actions` ecosystem keeps the SHA and the comment current.
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1  # v7.0.1
        with:
          persist-credentials: false
      - uses: docker/setup-buildx-action@f87e5991a6d7451dcb8d9637bfbc97413f497069  # v4.4.1

      # 1a. Pull request: build into the local daemon and scan it. No registry write, so a fork PR
      #     cannot publish.
      - if: github.event_name == 'pull_request'
        uses: docker/build-push-action@c3c9e263c25d99ce0380d002d59b67737d91b0dc  # v7.4.0
        with:
          load: true
          tags: ci-local/app:${{ github.sha }}
          cache-from: type=gha
          cache-to: type=gha,mode=max

      # 1b. Push to main: build ONCE and push by digest only. No tag points at it and nothing
      #     deploys it until the gate below passes; the deploy jobs receive this exact digest.
      - if: github.event_name == 'push'
        uses: docker/login-action@dbcb813823bdd20940b903addbd779551569679f  # v4.6.0
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      - id: push
        if: github.event_name == 'push'
        uses: docker/build-push-action@c3c9e263c25d99ce0380d002d59b67737d91b0dc  # v7.4.0
        with:
          outputs: type=image,name=ghcr.io/${{ github.repository }},push-by-digest=true,name-canonical=true,push=true
          cache-from: type=gha
          cache-to: type=gha,mode=max

      # 2. Gate. It scans the artifact that ships: the local build on a PR, the pushed digest on
      #    main. A non-zero exit fails the job, so no deploy job receives the digest.
      - uses: aquasecurity/trivy-action@ed142fd0673e97e23eac54620cfb913e5ce36c25  # v0.36.0
        with:
          image-ref: ${{ github.event_name == 'push' && format('ghcr.io/{0}@{1}', github.repository, steps.push.outputs.digest) || format('ci-local/app:{0}', github.sha) }}
          severity: CRITICAL,HIGH
          ignore-unfixed: true
          exit-code: 1

  deploy-staging:
    needs: build-scan-publish
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    timeout-minutes: 15
    environment: staging
    concurrency:              # one deploy per environment at a time; a newer push waits, never cancels
      group: deploy-staging
      cancel-in-progress: false
    steps:
      - name: Deploy
        env:                  # the DIGEST the gate scanned, never a tag: a tag can move after the scan
          IMAGE: ghcr.io/${{ github.repository }}@${{ needs.build-scan-publish.outputs.digest }}
        run: |
          # kubectl / fly / railway / etc.
          echo "Deploying $IMAGE"

  smoke-test:
    needs: deploy-staging
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - run: curl -f https://staging.example.com/health

  deploy-prod:
    needs: [build-scan-publish, smoke-test]
    runs-on: ubuntu-latest
    timeout-minutes: 15
    environment:
      name: production      # requires manual approval for prod
    concurrency:
      group: deploy-production
      cancel-in-progress: false
    steps:
      - env:
          IMAGE: ghcr.io/${{ github.repository }}@${{ needs.build-scan-publish.outputs.digest }}
        run: echo "Promoting $IMAGE to prod"   # the same digest staging ran, never a rebuild
```

## Principles

- **Fast:** cache downloads, run independent jobs side by side, build only what changed. Aim: PR under 5 minutes, commit to deploy under 15.
- **Clear:** a failure links to its step; a red main tells someone.
- **Safe:** `permissions:` at the top of every workflow, widened per job: the default is a repository setting you cannot see here. `${{ github.event.* }}` (titles, branches, bodies) goes through `env:`, never into `run:`. No `pull_request_target` on untrusted code.
- **Steady:** a time limit on every job. Fix flaky tests; do not retry them all.
- **Deploys:** by digest, never a rebuild. Rollback is the earlier digest, one command.

**GitOps instead:** CI builds the image and changes the digest in git; Argo CD or Flux applies it; rollback is a git revert.

## Enforcement

- Workflows: `actionlint`, `zizmor`, `.claude/scripts/ci-graph.py`, the `pipeline-integrity-scan` skill. `act` is a quick look, not proof of a gate.
- Secrets: `gitleaks` or `trufflehog`, as a commit hook **and** a CI job.
- Images: `hadolint` on the file, `trivy` or `grype` on the image (`container-build-scan`, `release-security`).
- Updates: Renovate or Dependabot. Merging patches on green is fine; never a major.
- Branch protection: required checks spelled as the jobs are, no force-push to the default branch.

## Forbidden

- Secrets or static cloud keys in workflow files.
- An action pinned to a branch, or to a tag in a privileged job.
- A scan skipped, only warning, or run after publishing.
- Publishing or deploying a rebuild of the scanned image, or `:latest` in production.
- One `cancel-in-progress: true` over a workflow that deploys or publishes.
