# Go loggers (slog, zap, zerolog, logrus)

Lint, in a scratch folder: golangci-lint with `sloglint` (`context: scope`, `static-msg: true`), `loggercheck`, `zerologlint`.
`zap.Error(err)` keeps the error; `zap.String("err", err.Error())` keeps text only. slog `*Context` calls carry `ctx`.
Capture: a slog JSON handler into a buffer; zap `observer`.
