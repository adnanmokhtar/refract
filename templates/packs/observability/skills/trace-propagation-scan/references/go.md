# Go tracing

- `defer tp.Shutdown(ctx)` in `main`; `os.Exit` skips it. `otelhttp.NewHandler` in, `otelhttp.NewTransport` out: `http.DefaultClient` and
  `http.Get` are not wrapped. Detached work: `context.WithoutCancel(ctx)`.
- Lint, in a scratch folder: golangci-lint with `contextcheck` (class 1; read each hit on `WithoutCancel`), `noctx` (class 3),
  `spancheck` with `checks: [end, record-error, set-status]` (class 4). Exporter for tests: `tracetest.NewSpanRecorder()`.
