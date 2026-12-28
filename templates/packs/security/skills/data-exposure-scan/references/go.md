# data-exposure-scan: Go

- fiber's default handler writes `err.Error()`; so does every `http.Error(w, err.Error(), 500)`. echo `e.Debug = true`.
- `_ "net/http/pprof"` and `expvar` register on the default mux: use a private listener.
- Redaction: `slog.HandlerOptions.ReplaceAttr`, a `LogValue()` method. `httputil.DumpRequest` logs everything.
- `http.FileServer(http.Dir("."))` serves dotfiles. `bytes.Equal` on a secret is the finding (`hmac.Equal`).
