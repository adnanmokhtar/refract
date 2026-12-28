# error-handling-scan: Go

Checked in October 2026: golangci-lint v2.14.

- **§1 to §3:** `errcheck`, `nilerr`; gosec `G104`
- **§4:** govet `lostcancel`; `errgroup` by reading
- **§5 to §6:** `errorlint`; govet `errorsas`
- **§7:** `bodyclose`; staticcheck `SA9001` (defer in a loop)
- **Proof at run time:** `go test -race`, goleak
- `golangci-lint run --new-from-merge-base=origin/main ./...` with these linters on.
