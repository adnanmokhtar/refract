# Ruby and PHP: what answers when nothing handles the error

**Rails.** `RecordNotFound` is a 404 page in production; `RecordNotUnique` and `InvalidForeignKey` are 500 unless rescued; `StaleObjectError` is a 409. `rescue_from StandardError` catches everything below it. `save` or `update` as a bare statement hides a `false`.
**Laravel.** Handlers live in `bootstrap/app.php` `withExceptions()`. `ModelNotFoundException` is a 404. `QueryException` (SQLSTATE 23000) is a 500. HTML or JSON depends on the `Accept` header unless `shouldRenderJsonWhen` covers the API. One `render` for `Throwable` with a fixed status flattens all.
