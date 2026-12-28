# Rails

What it answers, pages and queues by default: `references/ruby-php.md` of each detector.

- **Versions**: `rate_limit to:, within:` in controllers from 7.2; `params.expect(order: [:sku, :qty])` from 8.0 answers 400 for a wrong shape, where `require(…).permit(…)` can raise a 500; Solid Queue and Solid Cache are 8's defaults.
- **Responses**: `render json: record` sends every column. A serializer (blueprinter, alba, jbuilder) names the fields.
- **Callbacks**: `after_create` and `after_save` run inside the transaction, so a job or mail started there can run before the commit or for a row rolled back: `after_create_commit`. From 7.2 `perform_later` can wait for the commit (`enqueue_after_transaction_commit`): read the setting.
- `update_all`, `update_columns`, `insert_all` and `delete_all` skip validations and callbacks; the two updates leave `updated_at` old.
- `validates :x, uniqueness: true` loses the race: a unique index, and rescue `ActiveRecord::RecordNotUnique`.
- `default_scope` for soft delete also filters joins and new records; `unscoped` drops every scope, the tenant's too.
- `rack-attack` and `rate_limit` count in the cache store: a memory store counts per Puma worker.
- **Conditional**: `stale?` and `fresh_when` answer 304. Writes: compare `If-Match` with `lock_version`; `ActiveRecord::StaleObjectError` maps to 412 or 409.
- **Streaming**: `ActionController::Live`, `response.stream.close` in `ensure`, or it holds a Puma thread; rescue `ActionController::Live::ClientDisconnected`. Nothing arrives until the end: a middleware (`Rack::ETag` in Rack 2) is buffering; set `Last-Modified`.
- `find_each` ignores your order and goes by the primary key.
- **Paging**: `where("(created_at, id) < (?, ?)", t, id).order(created_at: :desc, id: :desc)`; `pagy_countless` when page numbers are wanted without the count.
- **Routes and spec**: `bin/rails routes`; the spec comes from rswag or a committed file.
