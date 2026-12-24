# coverage-gap: Go

## Go

- **Producer: every source file, branches on:** `go test -covermode=atomic -coverpkg=./... -coverprofile=cover.out ./...` → `gocover-cobertura < cover.out > coverage.xml`
- **Report:** `coverage.xml`
- **Trap:** no `-coverpkg` = a package counts only its own tests; **Go has no branch coverage** → `ONE-SIDED` is `N/A (no branch data)`, use `mutation-probe`
