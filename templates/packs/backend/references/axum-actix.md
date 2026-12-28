# Rust: axum and actix-web

Rows were read in the source of axum 0.8.9, `tower-http` 0.7.1 and actix-web 4.16.0; nothing here was run. Read the installed versions from `Cargo.lock` first.

**Routing (axum 0.8).** `/users/:id` and `/files/*rest` **panic when the router is built**: write `/{id}` and `/{*rest}`. A test that only builds the app catches it. `Option<Path<T>>` no longer swallows every error, and a tuple `Path<(A, B)>` must match the parameter count.

**A refused body.**

| Failure | axum `Json<T>` | actix `web::Json<T>` |
|---|---|---|
| missing or wrong `Content-Type` | **415** | **400** |
| malformed JSON | 400 | 400 |
| valid JSON, wrong shape | **422** | 400 |
| over the limit | 413 (2 MB) | 413 (2 MiB) |

Both answer `text/plain`, outside your error shape, unless the extractor is wrapped: axum `#[derive(FromRequest)] #[from_request(via(axum::Json), rejection(ApiError))]` or `axum_extra::extract::WithRejection`; actix `web::JsonConfig::default().error_handler(…)`.

**Body limit (axum).** `DefaultBodyLimit` covers `Bytes`, `String`, `Json` and `Form`, **not** an extractor that reads the raw `Body` stream: `tower_http::limit::RequestBodyLimitLayer`.

**Errors and panics.**

- actix: `impl ResponseError` with no `status_code` is a 500 whose body is the `Display` text.
- axum: one `impl IntoResponse for ApiError` is the mapping point. A `?` that turns `sqlx::Error::RowNotFound` or a unique violation (`23505`) into a catch-all variant answers 500.
- A panic needs `CatchPanicLayer` (axum; `CatchPanicLayer::custom` for a JSON body). Without it, and on actix: prove what happens with a route that panics.

**serde.** Unknown fields are ignored unless `#[serde(deny_unknown_fields)]`, which does not work with `flatten`. `#[serde(default)]` makes a missing field look like a sent `0`, `false` or `""`. Money as `f64` or a 64-bit id as a number loses digits in a JavaScript client: send text.

**Async.** Blocking work in a handler stops a runtime thread: `spawn_blocking`. A client that leaves drops the handler's future at its next `.await`: work that must finish goes to a spawned task or a queue.

**Routes and spec**: no command lists routes; read the router. Spec: utoipa or aide, when the project has one.
