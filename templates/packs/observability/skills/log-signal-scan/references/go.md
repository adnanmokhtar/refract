# Go loggers (slog, zap, zerolog, logrus)

Lint, in a scratch folder: golangci-lint with `sloglint` (`context: scope`, `static-msg: true`), `loggercheck`, `zerologlint`. Only slog's `*Context` calls carry `ctx`. Capture: a slog JSON handler into a buffer; zap `observer`.
