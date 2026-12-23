# xss-scan: Node servers

- **Raw hatches.** EJS `<%-`, Handlebars `{{{ }}}` and `SafeString`, Nunjucks `|safe` or `autoescape: false`, Pug `!=` and `!{}`, a template literal in `res.send`, a builder behind `res.type('text/html').send(...)`.
- **Sanitiser.** DOMPurify with jsdom, `sanitize-html`. **State in a script tag.** `serialize-javascript`, `devalue`.
- **CSP and framing.** `helmet()`, `@fastify/helmet` set both by default; bare Express sets neither.
- **CSRF.** `csrf-csrf` (signed double submit), `csrf-sync`, `@fastify/csrf-protection`. `csurf` is deprecated.
- **Cookies.** `res.cookie('__Host-sid', id, { httpOnly: true, secure: true, sameSite: 'lax', path: '/' })`; Fastify `reply.setCookie`, often through a helper that returns the options.
