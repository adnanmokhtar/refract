# xss-scan: Python servers

- A bare `jinja2.Environment()` escapes nothing; Flask escapes only `.html .htm .xml .xhtml .svg`, so `mail.j2` is raw. Also `|safe`, `mark_safe`, `Markup()`.
- Sanitiser: `nh3` (`bleach` is deprecated); python-markdown needs it.
- CSP: Django `SECURE_CSP` (6.0) or `django-csp`; `flask-talisman`. Framing: Django sets it; Flask and FastAPI do not.
- CSRF: Django on by default (`csrf_exempt` is the finding); Flask-WTF `CSRFProtect`; FastAPI none.
