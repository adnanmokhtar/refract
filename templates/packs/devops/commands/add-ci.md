---
description: Generate or update a CI workflow for the detected platform and stack.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-ci [platform] [--no-security]

Lint, typecheck, test, build and a security job, on the project's own platform. A workflow that already covers this gets an edit, not a rewrite.

## Phase 1: Read

- `CLAUDE.md`, `ai/stack.md`, the lockfile, and the scripts the project really has (`package.json`, `pyproject.toml`, `go.mod`, `Makefile`).
- Platform: `.github/workflows/`, `.gitlab-ci.yml`, `bitbucket-pipelines.yml`, `.circleci/config.yml`. None: ask when `askPolicy` says `technical: ask`; otherwise use GitHub Actions and say so.
- The nearest workflow already there: copy its job names, runner, setup steps and shell.
- One question at most: which jobs become required checks, and edit or replace when a workflow exists.

## Phase 2: Write

`@platform-engineer` writes the file, once, with a [brief](../../../snippets/delegation-brief.md): the file, the facts above, and the rules below by name. A later finding goes back to it as a new task; do not patch beside it. Not installed: print `HANDOFF UNROUTED (devops not installed) — @platform-engineer; written by the main session` and write it yourself.

- **When it runs**: pull requests, and pushes to the default branch.
- **Permissions**: `permissions: contents: read` at the top, always. Widen per job only: `packages: write` to push an image, `id-token: write` for keyless signing or cloud login.
- **Versions are looked up, not remembered**: `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name`. Never a branch. In a job with a write permission, an identity token, an environment or a secret, pin the full commit (`gh api repos/<o>/<r>/commits/<tag> --jq .sha`) with the version in a comment. Add `github-actions` to `dependabot.yml`.
- **Checkout**: `persist-credentials: false`, unless a later step pushes with git.
- **Jobs** run side by side; `needs:` only for a real dependency. `timeout-minutes` on every job. Runtime version from the project's file (`.nvmrc`, `go.mod`), not written here. Pin the runner label when the build must be repeatable.
- **Cache** the package manager's download cache, keyed by lockfile, OS and architecture; always run the install.
- **Tests** report coverage and fail under the project's own threshold, if it has one.
- **Security job**: `deps-audit` and `secret-scan-method`, beside the tests. `--no-security` leaves it out, and the output says so.
- **Untrusted text** (`github.event.*`: titles, branch names, bodies) goes through `env:` and is used as `"$VAR"`, never inside `run:`. No `pull_request_target` on fork code.
- **Image**: `hadolint --failure-threshold warning` first (a `DL1000` parse error is a failure). Build **once**: on a pull request load it; on the default branch push it by digest only. Scan that digest, then sign and deploy **that digest** with [`release-security`](../skills/release-security/SKILL.md).
- **Cancelling**: pull request runs cancel older ones (`group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.ref }}`, `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`). A job that deploys, publishes or migrates has its own `deploy-<environment>` group with `cancel-in-progress: false`. GitLab: `resource_group`, and `interruptible: true` only before it.

A whole workflow in this shape: `ai/patterns/cicd-pipeline.md`.

## Phase 3: Check what was written

Any row here is fixed before going on.

1. `python3 .claude/scripts/ci-graph.py <file> --check=pin-priv,deploy-concurrency,deploy-gate,timeout` prints nothing (GitHub Actions). Exit 2: `NOT-RUN`, never clean.
2. `pipeline-integrity-scan` on the file, every class.
3. `ci-security-scan` when the security pack is installed. Without it, the fallback searches in `pipeline-integrity-scan`, and say `security: owner pack not installed — fallback lane ran`.
4. `@ci-reviewer` reads the file. Not installed: say it was not reviewed.
5. After the commit, watch the first run to green (`gh run watch`; elsewhere poll the platform's CLI). Red stops here. On the second run the cache must hit.

## Phase 4: Record

`ai/runbooks/ci.md` (jobs, clearing the cache, changing secrets, the runner choice and why), one line in `ai/status.md` and `ai/dynamic/changelog.md`. Print the exact names to set as required checks; do not set them.

## Output

```
Created: .github/workflows/ci.yml
Jobs:    lint · typecheck · test · build · security → image (default branch)
Checks:  ci-graph 0 rows · pipeline-integrity-scan 0 · ci-security-scan 0 | fallback · ci-reviewer PASS
First run: green (3m 40s) · cache hit on the second
Set as required checks: ci / lint · ci / typecheck · ci / test · ci / build
```

A required check whose name matches no job blocks every pull request: compare them letter by letter.
