# request-path-scan on Go

One goroutine per request, so blocking I/O holds only its own goroutine: §4 is rarely a fault here. A lock held across I/O and a lost request `ctx` are.

| § | Search for | Good shape |
|---|---|---|
| 1 | calls in series that share nothing | `errgroup` |
| 2 | `for … { go ` | `errgroup.SetLimit(n)`, a semaphore channel |
| 6 | `io.ReadAll(r.Body)` | `http.MaxBytesReader`, `io.LimitReader`, streaming |
| 7 | `&http.Client{` or a new `Transport` in a function | one package client |
| 8 | `regexp.MustCompile(` in a function | package `var` |
| 10 | `mu.Lock()` before a call | copy, unlock, then call; `RWMutex`, shards |
| 12 | `http.Get(`, `http.DefaultClient`, `&http.Client{}`, `context.Background()` in a handler | `Timeout:`, `NewRequestWithContext(r.Context(), …)` |
| 13 | `http.ListenAndServe(`, `http.Server{` with no `ReadHeaderTimeout` | `ReadHeaderTimeout` and `IdleTimeout` set |
| 14 | `make(chan T, 10000)` | a small bound, refuse when full |
| 17, 18 | package-level `map`, `sync.Map`, `rate.NewLimiter(` | Redis |
| 19 | `os.Create(` | object storage |
| 20 | `cron.New(`, `gocron.`, `goose up` at start | a lock or one runner |
| 22 | `go func() { deliver() }()` in a handler | a queue or outbox |
| 23, 24 | `ReportBatchItemFailures`, consumer groups | partitions ≥ consumers; dedupe on message id |

Defaults: `http.Client` has no timeout. Go 1.23 changed timer collection, Go 1.25 made `GOMAXPROCS` follow the container limit.
Linters: `golangci-lint run --enable=noctx,bodyclose,contextcheck`, `gosec -include=G112,G114`. Proof: `testing.AllocsPerRun`, `pprof` mutex profile.
