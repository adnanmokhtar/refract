# ci-security-scan: other platforms

Scanners see little here. Reading is the lane of record.

| Platform | Text that becomes code | Flag | Safe form |
|---|---|---|---|
| **GitLab** (9a) | `$[[ inputs.x ]]`; `eval` or `sh -c` on `$CI_MERGE_REQUEST_*`, `$CI_COMMIT_*`; unquoted use | `include: project` with no 40-hex `ref:`, `remote` with no `integrity:`, component at `@main` or `@~latest`, image with no digest, `unprotect: true`, `fallback_keys`, public artifacts, `pipeline_variables: true` | `"$CI_…"` quoted; `spec:inputs` with `options:` or `regex:` |
| **CircleCI** (9b) | `<< pipeline.git.branch >>`, `<< parameters.x >>` in `command:` | orbs at `@volatile`, `@dev:` or a major only; image with no digest; secrets passed to forks (a setting) | `"$CIRCLE_BRANCH"`, orbs at full version, restricted contexts |
| **Bitbucket** (9c) | unquoted `$VAR` | `pipe: …:1`, image with no digest, secured variables in `pull-requests:`, an echoed secret | full versions, restricted deployment environments, `oidc: true` |
| **Azure** (9d) | `$(System.PullRequest.*)`, `$(Build.SourceVersionMessage)` in `script:`; `##vso[task.setvariable]` fed from it | `persistCredentials: true`, `resources.repositories` with no tag or SHA, image with no digest | `env:` plus `"$VAR"`, `target.settableVariables` |
| **Jenkins** (9e) | a double-quoted `sh "…${env.CHANGE_TITLE}…"`, `${params.X}` | `"${TOKEN}"` in `withCredentials` (lands on the command line), `@Library('x@master')`, `trustEverybody`, `TrustContributors`, `agent any` with executors on the controller | `sh '… $VAR'`, library at a tag or SHA |

- A `project:` under GitLab `trigger:` is a downstream, not an include.
- docker/metadata-action has a `tags:` input: check that a 5b match is under `on:`.
- YAML 1.1 reads `on:` as `true`: another YAML reader may see no triggers.
- `workflow_run` alone is not a finding. Its artifact, cache or head checkout is.
