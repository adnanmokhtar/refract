# Go: net/http, chi, gin, echo, fiber

What the decoder, the routers and `http.Error` do by default: `references/go.md` of each detector.

- **Versions**: loop variables are per iteration only when `go.mod` says `go 1.22` or later, whatever the toolchain. `http.ServeMux` matches methods and `{id}` from 1.22. `slog` from 1.21.
- **Server timeouts are all zero** in `http.Server{}`: set `ReadHeaderTimeout`, `ReadTimeout`, `IdleTimeout`. `WriteTimeout` also cuts streams; clear it for one route with `http.NewResponseController(w).SetWriteDeadline(time.Time{})`. `http.DefaultClient` has no timeout.
- **Context**: pass `r.Context()` into every query and call. Work that must outlive the request takes `context.WithoutCancel(ctx)` with its own timeout, or it dies when the handler returns.
- **Goroutines**: a panic in one started by a handler ends the process; the router's recover does not cover it. `errgroup.WithContext` with `SetLimit(n)`.
- **Errors**: wrap with `%w`, compare with `errors.Is` and `errors.As`. A nil `*MyError` returned as `error` is not nil.
- **database/sql**: `rows.Close()` and `rows.Err()` after the loop; `SetMaxOpenConns` (unlimited by default) and `SetConnMaxLifetime`. A query on `db` inside a transaction runs outside it.
- **fiber** reuses its buffers: a value from `c.Params` or `c.Body` kept after the handler, or in a goroutine, changes; copy it. It is not `net/http`.
- `x/time/rate` and `httprate` count in one process; a shared limit needs a Redis store.
- **Streaming**: `http.NewResponseController(w).Flush()` after each record; a middleware that wraps the writer without `Unwrap` breaks it.
- `http.ServeContent` answers 304 and 412 once `ETag` is set; for JSON both are yours.
- **Routes and spec**: `chi.Walk`, gin `engine.Routes()`, echo `e.Routes()`; the plain mux has no list, so read the `Handle` calls. Spec: `swag init`, huma or oapi-codegen, when the project has one.
