# data-exposure-scan: Go

- **Error handler.** Every `http.Error(w, err.Error(), 500)`; gin `c.JSON`; echo `HTTPErrorHandler`; fiber's default handler writes `err.Error()`. **Debug.** echo `e.Debug = true`.
- **Surfaces.** `_ "net/http/pprof"` and `expvar` on the default mux: use a private listener.
- **Over-returning.** `json:"-"` on secret fields.
- **Redaction.** `slog.HandlerOptions.ReplaceAttr`, a `LogValue()` method. `httputil.DumpRequest` logs everything.
- **Served folders.** `http.FileServer(http.Dir("."))` serves dotfiles.
- **Compare.** `subtle.ConstantTimeCompare`, `hmac.Equal`; `bytes.Equal` is the finding.
