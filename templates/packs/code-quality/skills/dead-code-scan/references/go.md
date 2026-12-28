# dead-code-scan: Go

Checked in October 2026.

- **§1:** `deadcode -test ./...` when installed (to enable: `go install golang.org/x/tools/cmd/deadcode@latest`; an audit never fetches it) (reachability from `main`; `-whylive=<func>` explains a survivor); staticcheck `U1000` (golangci `unused`)
- **§3:** the compiler rejects unused imports and locals; staticcheck `SA4*`; `go vet`
- **Traps:** `deadcode` needs a `main` package. On a library module, every exported function looks unreachable
