# xss-scan: Rails

- `raw`, `.html_safe`, `<%== %>`; Redcarpet needs `filter_html`.
- `SAMEORIGIN` framing and `protect_from_forgery` are on by default; `skip_before_action :verify_authenticity_token` is the finding. CSP is an initializer, off until written.
