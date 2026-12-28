# xss-scan: Spring

- `th:utext`, JSP `<%= %>` and bare `${}` do not escape.
- Spring Security denies framing by default and sets **no CSP**. CSRF is on by default: `.csrf().disable()` on an app that logs in with a session cookie is the finding.
