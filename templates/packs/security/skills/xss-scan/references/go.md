# xss-scan: Go servers

- `text/template` for HTML, `template.HTML/JS/URL/HTMLAttr(x)`; goldmark only with `html.WithUnsafe()`. Sanitiser: `bluemonday`.
- CSRF: `http.CrossOriginProtection` (1.25), `gorilla/csrf`.
