# data-exposure-scan: PHP and Laravel

- `APP_DEBUG` with Ignition is code execution; Debugbar, Telescope, Horizon and Symfony `/_profiler` reachable.
- `$model->toArray()` returns all but `$hidden`: use API Resources.
- `#[\SensitiveParameter]` keeps arguments out of traces. `expose_php = Off`.
- Compare: `hash_equals($known, $given)`.
