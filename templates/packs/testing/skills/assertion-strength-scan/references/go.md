# assertion-strength-scan: Go

## Go

- **Case declaration · assertion shape:** `func TestX(t *testing.T)` · `t.Error`, testify
- **Lint lane:** golangci-lint 2.14 + testifylint 1.6.4: `useless-assert`, `go-require`, `require-error`, `error-nil`
- **Runtime switch:** `-race`; a `require` in a goroutine is lost
