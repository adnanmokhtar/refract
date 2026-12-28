# correctness-smell-scan: Go

Checked in October 2026: golangci-lint v2.14, staticcheck 2026.2.1. A class not listed has no rule here: read.

- **§1:** staticcheck `SA4017`; govet `unusedresult`
- **§2:** `SA4000`, `SA4012`, `errorlint`; govet `bools`
- **§3:** govet `copylocks`, `shadow`, `loopclosure` (only `go` < 1.22), `appends`; `go test -race`
- **§4:** gosec `G115`, `G109`; govet `sortslice`; `durationcheck`
- **§5:** `exhaustive` with `default-signifies-exhaustive: false`
- **§6:** govet `timeformat`; `SA1002`
- `golangci-lint run ./...`
- `exhaustive` with `default-signifies-exhaustive: true` counts any `default` as complete: read it as off.
