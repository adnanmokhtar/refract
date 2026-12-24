# Rules and commands that find logic bugs: Go

Read the installed version and the enabled rules first; these were checked in October 2026: golangci-lint v2.14, staticcheck 2026.2.1. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** staticcheck `SA4017`; govet `unusedresult`
- **§2 equality, logic, regex:** `SA4000`, `SA4012`, `errorlint`; govet `bools`
- **§3 shared or captured state:** govet `copylocks`, `shadow`, `loopclosure` (only `go` < 1.22), `appends`; `go test -race`
- **§4 numbers, bounds, order:** gosec `G115`, `G109`; govet `sortslice`; `durationcheck`
- **§5 switch, fallthrough:** `exhaustive` with `default-signifies-exhaustive: false`
- **§6 time, locale, text:** govet `timeformat`; `SA1002`
- **§7 breakpoints:** no rule: the script's group and reading

- `golangci-lint run ./...`
- `exhaustive` with `default-signifies-exhaustive: true` counts any `default` as complete: read it as off.
