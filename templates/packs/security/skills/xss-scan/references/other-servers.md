# xss-scan: Go and Rails servers

## Go

- `text/template` for HTML, `template.HTML/JS/URL/HTMLAttr(x)`; goldmark only with `html.WithUnsafe()`. Sanitiser: `bluemonday`.
- CSRF: `http.CrossOriginProtection` (1.25), `gorilla/csrf`.

## Rails

- `raw`, `.html_safe`, `<%== %>`; Redcarpet needs `filter_html`.
- `SAMEORIGIN` framing and `protect_from_forgery` are on by default; `skip_before_action :verify_authenticity_token` is the finding. CSP is an initializer, off until written.
