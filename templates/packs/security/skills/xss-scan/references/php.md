# xss-scan: PHP and Laravel

- **Raw hatches.** Blade `{!! !!}`, Twig `|raw`, plain `echo` and `<?=`. **Sanitiser.** HTML Purifier; Parsedown `setSafeMode(true)`; league/commonmark `html_input: 'escape'` with `allow_unsafe_links: false`.
- **Headers.** `spatie/laravel-csp`; no framing header by default.
- **CSRF.** `@csrf` with `VerifyCsrfToken`; `validateCsrfTokens(except: […])` over cookie routes is the finding.
- **Cookies.** `config/session.php`: `secure` comes from the environment, and unset means off.
