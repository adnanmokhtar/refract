# data-exposure-scan: PHP and Laravel

- **Error handler.** `withExceptions()` in `bootstrap/app.php`, `Handler.php` before 11. **Debug.** `APP_DEBUG`, `display_errors`; Ignition with debug on is code execution; Debugbar, Telescope, Horizon and Symfony `/_profiler` reachable.
- **Over-returning.** `$model->toArray()`; use `$hidden` or API Resources.
- **Redaction.** A Monolog processor; `#[\SensitiveParameter]` keeps arguments out of traces.
- **Headers.** `expose_php = Off`.
- **Compare.** `hash_equals($known, $given)`; `strcmp` and `==` are the finding.
