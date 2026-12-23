# xss-scan: Go servers

- **Raw hatches.** `text/template` for HTML, `template.HTML/JS/URL/HTMLAttr(x)`, `fmt.Fprintf(w, "<p>%s</p>", q)`. Use `html/template`.
- **Sanitiser.** `bluemonday`; goldmark without `html.WithUnsafe()`.
- **CSP and framing.** By hand or `unrolled/secure`. **CSRF.** `http.CrossOriginProtection` (1.25), `gorilla/csrf`.
- **Cookies.** `http.Cookie{HttpOnly, Secure, SameSite}`.
