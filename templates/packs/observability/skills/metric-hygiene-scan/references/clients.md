# Metric clients: what decides a verdict

| Stack | Facts |
|---|---|
| Node | prom-client 15: a second registration of one name throws; default buckets 0.005 to 10 s. `fastify-metrics` labels by route template. `@willsoto/nestjs-prometheus` gives `/metrics` and no request metrics. Terminus `check([])` answers ok. Scrape: `await register.metrics()` |
| Python | `prometheus_client` adds `_total` to counters; a second registration raises. The FastAPI instrumentator uses templates. Scrape: `generate_latest(REGISTRY)` |
| Go | `MustRegister` panics on a duplicate, so it belongs in `init`, `main` or a constructor. `DefBuckets` is 0.005 to 10 s. chi `RoutePattern()`, gorilla `GetPathTemplate()`. Scrape: `testutil.CollectAndCount`. Lint: golangci-lint `promlinter` |
| JVM | Spring's `http.server.requests` uses the templated uri. `publishPercentiles` with no `publishPercentileHistogram` cannot be combined across replicas. Scrape: `SimpleMeterRegistry` |
| .NET | `MapHealthChecks(path)` with no `Predicate` runs every check. ASP.NET Core's `http.route` is a template. Scrape: `MetricCollector<T>` |
| Ruby, PHP | Yabeda tags by controller and action; promphp `getOrRegisterCounter` is safe to call twice |
