# suite-execution-scan: Go

- List: `go test -list '.*' ./...`, and again with each build tag.
- Mask: a hard-coded `-run`. Retry: `gotestsum --rerun-fails`.
