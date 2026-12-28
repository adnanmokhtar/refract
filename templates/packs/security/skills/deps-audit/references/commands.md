# deps-audit: commands

```bash
OUT="$(mktemp -d "${TMPDIR:-/tmp}/deps-audit.XXXXXX")"
osv-scanner scan source --lockfile=<path> --format json > "$OUT/osv.json"      # or: osv-scanner scan source -r .
npm audit --json --omit=dev > "$OUT/audit.json"          # npm 7 and later: .vulnerabilities
pnpm audit --json > "$OUT/audit.json"                    # .advisories; run again with --prod and compare
pip-audit --format json --output "$OUT/audit.json"
cargo audit --json > "$OUT/audit.json"
composer audit --format=json > "$OUT/audit.json"
govulncheck -json ./... > "$OUT/audit.json"
bundler-audit check --update --format json > "$OUT/audit.json"
curl -s 'https://api.first.org/data/v1/epss?cve=<CVE>,<CVE>' | jq -r '.data[] | "\(.cve)  epss \(.epss)"'
curl -s https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json -o "$OUT/kev.json"
curl -s https://api.osv.dev/v1/vulns/<id>                # the advisory record
```

osv-scanner from a local image only; send the lockfile through stdin, since a mount may be empty:

```bash
docker run --pull=never --rm -i --entrypoint sh ghcr.io/google/osv-scanner -c \
  'mkdir /w && cat > /w/pnpm-lock.yaml && /osv-scanner scan source --lockfile=/w/pnpm-lock.yaml --format json' < pnpm-lock.yaml > "$OUT/osv.json"
```
It ran only if stderr says `found N packages` with N above 0. To enable: `brew install osv-scanner`.

pnpm and npm audits do not see a package that comes from a URL or tarball; osv-scanner does.
