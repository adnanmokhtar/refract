# assertion-strength-scan: Go

- **Lint:** golangci-lint 2.14 with testifylint 1.6.4: `useless-assert`, `go-require`, `require-error`, `error-nil`
- **Strict switch:** `-race`. A `require` in a goroutine is lost
