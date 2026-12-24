# request-path-scan on Ruby (Rails on Puma, Sidekiq)

Puma threads × workers under one GVL each: CPU in a controller delays its siblings. The database pool must be at least the thread count.

| § | Search for | Good shape |
|---|---|---|
| 2 | `Thread.new` per item | `concurrent-ruby` with a fixed pool |
| 5 | `BCrypt::Password.create`, image work in a controller | a job |
| 6 | no `Rack::Deflater` and none at the proxy | compress at the edge |
| 12 | `Net::HTTP.get(`, `Faraday.new(` with no timeout | `open_timeout` and `read_timeout` |
| 16, 17 | `session_store`, `:memory_store`, `adapter: sqlite3` | Redis or database |
| 18 | `Rack::Attack`, `rate_limit to:` on a per-process cache | a shared `cache_store` |
| 19 | `active_storage.service = :local` | object storage |
| 20 | `Rufus::Scheduler`, `db:migrate` at start (Rails lets one run and fails the others) | solid_queue or good_job recurring, a release step |
| 21 | cable `adapter: async` | the Redis or database adapter |
| 22 | `queue_adapter = :async` | Sidekiq, solid_queue |
| 23, 24 | `:concurrency:`, `sidekiq_options retry`, `def perform` with no dedupe | pool ≥ concurrency; idempotent jobs |
