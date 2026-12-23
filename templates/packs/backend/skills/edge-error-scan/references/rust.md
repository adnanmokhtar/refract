# Rust: what answers when nothing handles the error

**axum.** `Json` and other extractor failures answer 400, 415 or 422 in plain text without a custom rejection. A panic closes the connection without `CatchPanicLayer`. **actix-web.** `ResponseError` is a 500 unless `status_code` is set. **sqlx.** `RowNotFound` is a 500 unless mapped to 404.
