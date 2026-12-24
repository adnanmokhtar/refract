# xss-scan: Rails

- **Raw hatches.** `raw`, `.html_safe`, `<%== %>`. **Sanitiser.** the `sanitize` helper; Redcarpet `filter_html`.
- **Headers.** `content_security_policy` initializer; `SAMEORIGIN` framing by default.
- **CSRF.** `protect_from_forgery` on by default; `skip_before_action :verify_authenticity_token` is the finding.
- **Cookies.** `session_store … secure:, same_site:`, `cookies[:k] = { httponly:, secure: }`.
