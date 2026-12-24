# Rules and commands that find hidden errors: Go

Read the installed version and the enabled rules first; these were checked in October 2026: golangci-lint v2.14. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** `errcheck`, `nilerr`; gosec `G104`
- **§4 async:** govet `lostcancel`; `errgroup` by reading
- **§5 to §6 catch-all, cause, finally:** `errorlint`; govet `errorsas`
- **§7 paired state:** `bodyclose`; staticcheck `SA9001` (defer in a loop)
- **Runtime hook (proof):** `go test -race`, goleak

- `golangci-lint run --new-from-merge-base=origin/main ./...` with these linters on.
