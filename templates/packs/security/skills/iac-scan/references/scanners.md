# iac-scan: scanner lanes

Run only what is installed. Absent: the ledger row reads `NOT-INSTALLED` with the install command. `$SCAN` is the scratch folder the script printed; nothing is written into the repo.

```bash
checkov -d . --skip-path node_modules --skip-path vendor -o json -o sarif --output-file-path "$SCAN/checkov" --quiet --compact
trivy config --skip-dirs node_modules --skip-dirs vendor --format json --output "$SCAN/trivy-config.json" .
zizmor --offline --persona=auditor --format json .github/workflows > "$SCAN/zizmor.json" 2> "$SCAN/zizmor.err"
actionlint -format '{{json .}}' > "$SCAN/actionlint.json"
kube-linter lint --add-all-built-in --exclude schema-validation --format json "$SCAN"/rendered-*.yaml > "$SCAN/kube-linter.json"
gixy -f json <nginx.conf> > "$SCAN/gixy.json"
semgrep scan --metrics=off --config p/dockerfile --config p/docker-compose --config p/kubernetes --config p/terraform \
  --config p/github-actions --config p/nginx --exclude node_modules --exclude vendor --json-output="$SCAN/semgrep-iac.json" > /dev/null
docker run --pull=never --rm -i "hadolint/hadolint:v2.15.1@$HADOLINT_DIGEST" hadolint -f json --failure-threshold warning - < <Dockerfile>
```

A scanner image that is already local may stand in for a missing binary: `--pull=never`, by version **and** digest, fed through stdin. A different digest under the same version is a stop.

| Install | Tools |
|---|---|
| `brew install` | hadolint, trivy, kube-linter, kubescape, helm, zizmor, actionlint |
| `pipx install` | checkov, semgrep, gixy-ng |

## When a clean result is false

- **hadolint, checkov, trivy** pass a multi-stage file whose `USER` is only in the builder. Group 2a is the check of record. hadolint skips a whole file on one `DL1000`.
- **semgrep `p/docker-compose`** matches only files with a top-level `version:`. checkov and trivy do not read compose.
- **"World-open port" rules** cover 22 and 3389 only. Read every CIDR hit's port.
- **zizmor**: exit 3 = no input; 11 to 14 = findings; read `zizmor.err` for files it could not parse. Refuse versions below 1.28 (they logged credentials).
- **kubescape** with no path scans the live cluster. Always pass the path and `--keep-local`.
- **checkov `github_actions`, `gitlab_ci`** can read 0 resources from a valid file.
- **trivy in Docker** with a bind mount of a temp folder finds 0 files and exits 0. Pipe a tarball in.
- **gixy-ng** skips an absolute `include` with only a warning: scan a copy with the includes rewritten. Never pass `--fix`: it edits in place.
- **Helm templates** are not manifests. Scan the rendered output with the environment's values.
- Caddy, Apache, Traefik, Pulumi and GitLab CI have no useful scanner: read them.

Suppressions to list: `# hadolint ignore=`, `.hadolint.yaml`, `#checkov:skip=`, `checkov.io/skip`, `#trivy:ignore:`, `.trivyignore`, `#tfsec:ignore:`, `ignore-check.kube-linter.io/`, `# nosemgrep`, `# zizmor: ignore[`, `zizmor.yml`.
