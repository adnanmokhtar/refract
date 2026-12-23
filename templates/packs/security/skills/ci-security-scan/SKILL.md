---
name: ci-security-scan
description: "Use when asked to check CI pipelines for security (GitHub Actions, GitLab, CircleCI, Bitbucket, Azure, Jenkins): outside code or text in a privileged job, unpinned actions, token rights, cache poisoning, gates that can be passed."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ci-security-scan

The fault: someone outside the team can steer what a job runs, and that job holds a token, a secret, a cloud role or the published artifact.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/ci-security-scan.sh <root>`; group **N** feeds class **§N**, and `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Read the **whole job** for each hit: trigger, `if:`, `permissions:`, secrets, `environment:`, every step before the sink. Then link files: a caller feeds a composite action, a pull request's cache feeds a release, one workflow's artifact is run by the next.
3. GitLab, CircleCI, Bitbucket, Azure, Jenkins: [`references/platforms.md`](references/platforms.md). Installed scanners: [`references/tools.md`](references/tools.md).
4. Settings do not show in YAML: default token power, fork approval, reviewers, rulesets. Read them with `gh api` GETs. Not readable, or offline: print `mode: offline`, treat a job with no `permissions:` as able to write, mark §8 `blocked (settings unread)`.

**When text becomes code decides most verdicts.** Substituted into the script before the shell reads it (`${{ }}`, `$[[ ]]`, `<< >>`, `$(macro)`, a Groovy string) is code. A quoted shell variable is data.

**Severity = who can start it × what the job holds.** Defaults assume anyone (`pull_request_target`, `issue_comment`, `issues`, `discussion`, a fork) and a job that can write. One step lower for collaborators only, or a token that only comments or labels. A read-only job with no secrets is Hardening, unless a privileged job restores its cache.

## Classes

### 1. Privileged trigger runs untrusted code
CWE-829 · critical. `pull_request_target`, `workflow_run`, a comment or a label, then a checkout of the pull request (head sha, `refs/pull/`, `gh pr checkout`, `git fetch pull/`) or a download of its artifact, then **any** step that runs it: install, build, test, `./script`, `uses: ./`. Comment jobs need an `author_association` check. `actions/checkout` v7 and its 2026-07 backports refuse a fork's ref on the first two triggers only.
Fix: build on `pull_request`; the privileged follow-up reads the result as data.

### 2. Expression injection
CWE-94/78 · critical. `${{ }}` holding a title, body, branch, comment, commit message, `inputs.*`, `matrix.*` or a step's output **inside** `run:`, `script:` or a composite `run:`. In `with:` or `env:` it is data, until `${{ env.X }}` puts it back or it is written to `GITHUB_ENV`, `GITHUB_PATH` or a loader variable. File names from a pull request count. Numbers, SHAs and comparisons do not.

### 3. AI agent fed outside text
CWE-77 · critical with a shell and secrets, else high. Who can start it (or does `allowed_non_write_users` widen it)? Does outside text reach the prompt, or can the agent fetch it? What may it do? Does a later step run its output? The model side is `@llm-security-reviewer`'s.

### 4. Pinning × privilege
CWE-829/494 · high in a privileged job, medium for an image, low for first-party or read-only. An action by tag, a reusable workflow at `@main`, an image with no digest, `curl | sh`, `@latest`, an action with a known compromise. 4a joins each to the job's power. Check a pinned composite's own `uses:`, and that a pinned SHA exists upstream. No bot keeping pins fresh: one row.

### 5. Cache and artifact trust
CWE-345 · high, critical when it feeds a publish. **CI-CACHE-POISON:** an outsider-startable job saves a cache in the default branch's scope; `contents: read` does not stop it. **CI-CACHE-RELEASE:** a release job restores one. An artifact of the whole folder carries `.git/config` and `.env`.
Fix: restore only in untrusted jobs, no restore in release jobs, upload the build folder only.

### 6. Credentials and OIDC
CWE-522/532/250. High: `toJSON(secrets)`, `secrets: inherit` to a mutable ref, values derived from a secret (not masked), `id-token: write` for the whole workflow, a secret in a job that runs dependencies. Medium: a long-lived publish token where OIDC exists, no `permissions:` block, a checkout that keeps its token (6f), a secret on a command line.

### 7. Gates an attacker can pass
CWE-290/697 · high in front of a merge or deploy. `github.actor == 'dependabot[bot]'` (whoever fired last), `contains('a b', github.ref)` (substring), an `if:` with text around `${{ }}` (always true).
Fix: the pull request's author and head repository; `contains(fromJSON('[…]'), github.ref)`.

### 8. Runners and repository settings
CWE-668 · critical for a self-hosted runner that outsiders can reach on a public repository. High: nobody must review `.github/workflows/**`. A workflow that posts secrets out, or came from an unusual author: stop and report at once.

### 9. Other platforms
As the GitHub class it matches. See the platforms file.

## Fix shape

```yaml
permissions: {}
jobs:
  triage:
    permissions: { issues: write }
    steps:
      - env: { TITLE: "${{ github.event.issue.title }}" }
        run: printf '%s\n' "$TITLE"
```

## Verification

Say it whole: *who* fires *which trigger*, whose job at `file:line` runs *their text or code* while holding *what*, and gains *what*. Apply `finding-verification.md` § 4 rows CIP1 to CIP11 and [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md) C3 and C6. A fix may not change `on:`, `if:`, `needs:` or `permissions:` of another job: `ci-graph.py --diff-guard=<base>` proves it.

## Not here

No attacker (a red build merges, what ships was not tested) → devops `pipeline-integrity-scan`; without that pack print `delivery integrity: not reviewed`. Leaked values → `secret-scan-method`. The cloud's trust policy → `iac-scan` §4.

## Never

Open a pull request, dispatch a workflow, call a write API, run an attack tool, or print a secret.

## Output

```
ci-security-scan — <repo>@<sha>   lanes: github-actions (14 workflows); others absent
Tool ledger: zizmor 1.30.1 RAN exit 14, 15 of 15 parsed · ci-graph.py RAN exit 1, 7 rows
1. .github/workflows/triage.yml:13   [report-with-fix]  critical
   §2 — ${{ github.event.issue.title }} inside run:; any account; issues: write.
   Fix: env: TITLE, then "$TITLE". CICD-SEC-4 · CWE-94
Class coverage: §1 checked (6 hits → 1; 2 by CIP6) · §3 N/A (no agent) · … all nine
```

Many hits: group 2a by expression and 4b by action, close each group once with its reason; never group a file with a privileged trigger. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
