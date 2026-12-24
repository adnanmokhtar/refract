# xss-scan: Spring

- **Raw hatches.** `th:utext`, JSP `<%= %>` and bare `${}`. Escaped: `th:text`, `<c:out>`.
- **Sanitiser.** OWASP Java HTML Sanitizer.
- **Headers.** Spring Security denies framing by default and sets **no CSP**. `frameOptions().disable()` is the finding.
- **CSRF.** On by default; `.csrf().disable()` on an app that logs in with a session cookie is the finding.
- **Cookies.** `server.servlet.session.cookie.*`.
