---
description: Generate or update a CI workflow for the detected platform and stack.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-ci [platform] [--no-security]

Lint, typecheck, test, build and a security job, on the project's own platform, built from the scripts the project really has. A workflow that already covers this gets an edit, not a rewrite.

## Phase 1: Decide

Platform: the CI files already there. None: ask when `askPolicy` says `technical: ask`; otherwise use GitHub Actions and say so. Copy the nearest workflow's job names, runner, setup steps and shell. One question at most: which jobs become required checks, and edit or replace when a workflow exists.

## Phase 2: Write

`@platform-engineer` writes the file, once, with a [brief](../../../snippets/delegation-brief.md): the file, the facts, and the rules below by name. A later finding goes back to it as a new task; do not patch beside it. Not installed: print `HANDOFF UNROUTED (devops not installed) — @platform-engineer; written by the main session` and write it yourself.

`ai/patterns/cicd-pipeline.md` in full, whose example is a whole workflow in this shape. The rules that get missed:

- **Versions are looked up, not remembered**: `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name`. In a job with a write permission, an identity token, an environment or a secret, pin the full commit (`gh api repos/<o>/<r>/commits/<tag> --jq .sha`), version in a comment, and add `github-actions` to `dependabot.yml`.
- **Permissions** `contents: read` at the top, widened per job. **Checkout** with `persist-credentials: false`, unless a later step pushes with git. **Untrusted text** (`github.event.*`) goes through `env:`, never inside `run:`. No `pull_request_target` on fork code.
- `timeout-minutes` on every job. The runtime version comes from the project's file. **Cache** the package manager's download cache and always run the install.
- **Security job**: `deps-audit` and `secret-scan-method`, beside the tests. `--no-security` leaves it out, and the output says so.
- **Image**: `hadolint --failure-threshold warning` first (a `DL1000` parse error is a failure). Build **once**: on a pull request load it; on the default branch push it by digest only, scan that digest, then sign and deploy **that digest** with [`release-security`](../skills/release-security/SKILL.md).
- **Cancelling**: pull request runs cancel older ones (`group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.ref }}`, `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`). A job that deploys, publishes or migrates has its own `deploy-<environment>` group with `cancel-in-progress: false`. GitLab: `resource_group`, and `interruptible: true` only before it.

## Phase 3: Check what was written

Any row here is fixed before going on.

1. `python3 .claude/scripts/ci-graph.py <file> --check=pin-priv,deploy-concurrency,deploy-gate,timeout` prints nothing (GitHub Actions). Exit 2: `NOT-RUN`, never clean.
2. `pipeline-integrity-scan` on the file, every class.
3. `ci-security-scan` when the security pack is installed. Without it, the fallback searches in `pipeline-integrity-scan`, and say `security: owner pack not installed — fallback lane ran`.
4. `@ci-reviewer` reads the file. Not installed: say it was not reviewed.
5. After the commit, watch the first run to green (`gh run watch`; elsewhere poll the platform's CLI). Red stops here. On the second run the cache must hit.

## Phase 4: Record

`ai/runbooks/ci.md` (jobs, clearing the cache, changing secrets, the runner choice and why), one line in `ai/status.md` and `ai/dynamic/changelog.md`. Print the exact names to set as required checks; do not set them. One that matches no job letter by letter blocks every pull request.

## Output

```
Created: .github/workflows/ci.yml
Jobs:    lint · typecheck · test · build · security → image (default branch)
Checks:  ci-graph 0 rows · pipeline-integrity-scan 0 · ci-security-scan 0 | fallback · ci-reviewer PASS
First run: green (3m 40s) · cache hit on the second
Set as required checks: ci / lint · ci / typecheck · ci / test · ci / build
```
