# suite-execution-scan: Go

## Go

- **Collected-list oracle:** `go test -list '.*' ./...` (and with each build tag)
- **Masking switches to look for:** `-run` hard-coded
- **Retry and its flaky gate:** `gotestsum --rerun-fails`
