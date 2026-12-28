# xss-scan: PHP and Laravel

- Blade `{!! !!}`, Twig `|raw`. Parsedown needs `setSafeMode(true)`; league/commonmark `html_input: 'escape'` with `allow_unsafe_links: false`.
- No framing header by default. `validateCsrfTokens(except: […])` over cookie routes is the finding.
- `config/session.php`: `secure` comes from the environment, and unset means off.
