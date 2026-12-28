# injection-scan: PHP and Laravel

- `orderBy($request->sort)`, `whereRaw`, `orderByRaw` splice. `mysql_real_escape_string` and `addslashes` do not end the taint.
- `assert($string)` runs code before PHP 8, `preg_replace` with `/e` before PHP 7. `proc_open([...])` with an array uses no shell.
- `$twig->createTemplate($input)`, `Blade::render($input)`.
- `LIBXML_NOENT` and `LIBXML_DTDLOAD` switch XXE on.
- A `phar://` path in any file function unserializes. Stopgap for `unserialize`: `['allowed_classes' => false]`.
- Input in `mail()` extra headers adds recipients. `a[$ne]=` becomes an array.
