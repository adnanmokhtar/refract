---
name: ci-security-scan
description: "Checks CI pipelines for ways an outsider can run code or reach secrets (GitHub Actions, GitLab, CircleCI, Bitbucket, Azure, Jenkins): outside text in a job, unpinned actions, token rights, cache poisoning. Not for flaky or skipped checks."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ci-security-scan

Someone outside the team can steer what a job runs, and that job holds a token, a secret, a cloud role or the published artifact.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/ci-security-scan.sh <root>`; group **N** feeds class **§N**. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

- Read the **whole job** for each hit, then link files: a caller feeds a composite action, a pull request's cache feeds a release, one workflow's artifact is run by the next.
- Not GitHub: [`references/platforms.md`](references/platforms.md). Installed scanners: [`references/tools.md`](references/tools.md).
- Settings do not show in YAML (default token power, fork approval, rulesets): read them with `gh api` GETs. Not readable: print `mode: offline`, treat a job with no `permissions:` as able to write, mark §8 `blocked (settings unread)`.
- **When text becomes code decides most verdicts.** Substituted before the shell reads it (`${{ }}`, `$[[ ]]`, `<< >>`, `$(macro)`, a Groovy string) is code; a quoted shell variable is data.
- **Severity = who can start it × what the job holds.** Defaults assume anyone and a job that can write. One step lower for collaborators only, or a token that only comments or labels. A read-only job with no secrets is Hardening, unless a privileged job restores its cache.

## Classes (the number is the §)

1. **Privileged trigger runs untrusted code** (critical): `pull_request_target`, `workflow_run`, a comment or a label, then a checkout or artifact of the pull request, then **any** step that runs it. Comment jobs need an `author_association` check. `actions/checkout` v7 and its 2026-07 backports refuse a fork's ref on the first two triggers only.
2. **Expression injection** (critical): `${{ }}` holding outside text **inside** `run:`, `script:` or a composite `run:`. In `with:` or `env:` it is data, until `${{ env.X }}` puts it back or it is written to `GITHUB_ENV` or `GITHUB_PATH`. File names from a pull request count; numbers and SHAs do not.
3. **AI agent fed outside text:** who can start it (does `allowed_non_write_users` widen it), can it fetch such text itself, does a later step run its output?
4. **Pinning × privilege:** high in a privileged job, low for first-party or read-only. Check a pinned composite's own `uses:`, and that the SHA exists upstream.
5. **Cache and artifact trust.** **CI-CACHE-POISON:** an outsider-startable job saves a cache in the default branch's scope; `contents: read` does not stop it. **CI-CACHE-RELEASE:** a release job restores one. An artifact of the whole folder carries `.git/config`.
6. **Credentials and OIDC:** `toJSON(secrets)`, `secrets: inherit` to a mutable ref, a value derived from a secret (not masked), `id-token: write` for the whole workflow, a secret in a job that runs dependencies, a checkout that keeps its token (6f).
7. **Gates an attacker can pass:** `github.actor == 'dependabot[bot]'` (whoever fired last), `contains('a b', github.ref)` (substring), an `if:` with text around `${{ }}` (always true).
8. **Runners and settings:** a self-hosted runner outsiders can reach on a public repository (critical); nobody must review `.github/workflows/**`. A workflow that posts secrets out: stop and report at once.
9. **Other platforms**, rated as the GitHub class it matches.

A finding says *who* fires *which trigger*, whose job at `file:line` runs *their text or code* while holding *what*, and gains *what*. Settled cases: `finding-verification.md` § 4 CIP1 to CIP11 and [`ci-platform-semantics.md`](../../../../snippets/ci-platform-semantics.md) C3, C6. A fix may not change `on:`, `if:`, `needs:` or `permissions:` of another job: `python3 .claude/scripts/ci-graph.py . --diff-guard=<base>` proves it.

**Never** open a pull request, dispatch a workflow, call a write API, run an attack tool, or print a secret.

No attacker (a red build merges) → devops `pipeline-integrity-scan`; without that pack print `delivery integrity: not reviewed`. The cloud's trust policy → `iac-scan` §4.

## Output

```
ci-security-scan — <repo>@<sha>   lanes: github-actions (14 workflows); others absent
Tool ledger: zizmor 1.30.1 RAN exit 14, 15 of 15 parsed · ci-graph.py RAN exit 1, 7 rows
1. .github/workflows/triage.yml:13   [report-with-fix]  critical
   §2 — ${{ github.event.issue.title }} inside run:; any account; issues: write.
   Fix: env: TITLE, then "$TITLE". CICD-SEC-4 · CWE-94
Class coverage: §1 checked (6 hits → 1; 2 by CIP6) · §3 N/A (no agent) · … all nine
```

Many hits: group 2a by expression and 4b by action, close each group once; never group a file with a privileged trigger. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
