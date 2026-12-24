# xss-scan: Python servers

- **Raw hatches.** `|safe`, `mark_safe`, `Markup()`, `{% autoescape off %}`, an f-string into `HttpResponse` or `HTMLResponse`. A bare `jinja2.Environment()` escapes nothing; Flask escapes only `.html .htm .xml .xhtml .svg`, so `mail.j2` is raw.
- **Sanitiser.** `nh3` (`bleach` is deprecated); python-markdown needs it.
- **CSP.** Django `SECURE_CSP` (6.0) or `django-csp`; Flask `flask-talisman`; FastAPI a middleware. **Framing.** Django sets it; Flask and FastAPI do not.
- **CSRF.** Django on by default (`csrf_exempt` is the finding); Flask-WTF `CSRFProtect`; FastAPI none.
- **Cookies.** `SESSION_COOKIE_SECURE`, `_HTTPONLY`, `_SAMESITE`; `set_cookie(…, secure=, httponly=, samesite=)`.
