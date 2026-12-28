# coverage-gap: Go

- `go test -covermode=atomic -coverpkg=./... -coverprofile=cover.out ./...` → `gocover-cobertura < cover.out > coverage.xml`
- With no `-coverpkg` a package counts only its own tests.
- **Go has no branch coverage:** `ONE-SIDED` is `N/A (no branch data)`; use `mutation-probe`.
