# ci-security-scan: tools

`RAN` needs a version, an exit code and a count of files parsed. A tool that parsed nothing is `NOT-RUN`. Absent: `NOT-INSTALLED` with the install command; never download one. Output goes to a scratch folder.

| Tool | Command | When a clean result is false |
|---|---|---|
| zizmor ≥ 1.28 (older logged credentials) | `zizmor --offline --persona=regular --format=json .`, then `--persona=auditor` | exit 3 = no input; 11 to 14 = findings; `--format=sarif` forces exit 0; read stderr for `failed to parse input`. Misses the comment-triggered checkout, agent prompts, artifact runs; flags every `workflow_run` |
| poutine | `poutine analyze_local . --format json -q --fail-on-violation` | without the last flag it exits 0 with findings; needs a git repository. Best on Azure |
| octoscan (GPL-3.0: run, never copy) | `octoscan scan <file> --oneline`, one file per run | given a folder it reports nothing |
| actionlint | `actionlint -format '{{json .}}'` | exit 3 = no project; trusts `inputs.*` |
| checkov | `checkov -d . --framework circleci_pipelines bitbucket_pipelines azure_pipelines -o json --compact` | images only; 0 resources = NOT-RUN |
| `ci-graph.py` | `python3 .claude/scripts/ci-graph.py . --check=pin-priv` | exit 2 = NOT-RUN |

- A local image may stand in for a missing binary: `docker run --pull=never`, by version and digest, through stdin. A changed digest under one version is a stop.
- Install: `pipx install zizmor==1.30.1`, `pipx install checkov==3.3.26`, `brew install actionlint`.
- scorecard's dangerous-workflow check is not proof. gato-x is an attack tool: never use its attack modes.
- Settings, all GET: `repos/O/R` (private, forking), `actions/permissions`, `actions/permissions/workflow`, `actions/permissions/fork-pr-contributor-approval`, `environments`, `rulesets`, `actions/runners`, `actions/oidc/customization/sub`, `releases/tags/<tag>` (`immutable`). `ci-graph.py --settings-dir=DIR` reads saved copies.
