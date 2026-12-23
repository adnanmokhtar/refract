# Tools that find unused and unreachable code: Go

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** `deadcode -test ./...` when installed (to enable: `go install golang.org/x/tools/cmd/deadcode@latest`; an audit never fetches it) (reachability from `main`; `-whylive=<func>` explains a survivor); staticcheck `U1000` (golangci `unused`)
- **§3 unreachable / constant condition:** the compiler rejects unused imports and locals; staticcheck `SA4*`; `go vet`
- **Traps:** `deadcode` needs a `main` package. On a library module, every exported function looks unreachable
