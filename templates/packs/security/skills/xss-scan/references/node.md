# xss-scan: Node servers

- EJS `<%-`, Handlebars `{{{ }}}` and `SafeString`, Nunjucks `|safe` or `autoescape: false`, Pug `!=` and `!{}`, a builder behind `res.type('text/html').send(...)`.
- State in a script tag: `serialize-javascript`, `devalue`.
- `helmet()` and `@fastify/helmet` set CSP and framing by default; bare Express sets neither.
- CSRF: `csrf-csrf` (signed double submit), `csrf-sync`, `@fastify/csrf-protection`. `csurf` is deprecated.
- Fastify `reply.setCookie` often goes through a helper that returns the options: read it.
