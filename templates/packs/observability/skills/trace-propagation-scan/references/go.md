# Go tracing

- `os.Exit` skips `defer tp.Shutdown(ctx)`. `http.DefaultClient` and `http.Get` are not wrapped: `otelhttp.NewTransport`.
- Lint, in a scratch folder: golangci-lint with `contextcheck` (class 1; read each hit on `WithoutCancel`), `noctx` (class 3), `spancheck` with `checks: [end, record-error, set-status]` (class 4). Tests: `tracetest.NewSpanRecorder()`.
