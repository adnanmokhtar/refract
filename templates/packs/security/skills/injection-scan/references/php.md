# injection-scan: PHP and Laravel

- **SQL.** Splices: `DB::raw($x)`, `whereRaw`, `orderByRaw`, `orderBy($request->sort)`, `$pdo->query("…$x")`, `mysqli_query`. Binds: `?` and `:named`. `mysql_real_escape_string` and `addslashes` do not end the taint.
- **Process.** `exec`, `system`, `shell_exec`, `passthru`, `popen`, backticks → `proc_open([...])` with an array.
- **Eval.** `eval`, `assert($string)` before PHP 8, `create_function`, `preg_replace` with `/e` before PHP 7.
- **Templates.** `$twig->createTemplate($input)`, `Blade::render($input)`.
- **XML.** `LIBXML_NOENT`, `LIBXML_DTDLOAD` on `simplexml_load_string` or `loadXML`.
- **LDAP.** `ldap_escape($u, '', LDAP_ESCAPE_FILTER)`.
- **Mail.** Input in `mail()` extra headers adds recipients: use the mail library's address call.
- **Deserializers.** `unserialize($input)`; a `phar://` path in any file function unserializes → `json_decode`; stopgap `['allowed_classes' => false]`.
- **NoSQL.** `a[$ne]=` becomes an array.
- **ReDoS.** `preg_quote($q, '/')`.
