# file-access-scan: PHP and Laravel

- `getClientMimeType()`, `getClientOriginalExtension()` are the client's; `mimes:` and `mimetypes:` read the content. PHP base-names `$_FILES[…]['name']`.
- `storage:link`, `public_path()`: PHP-FPM or a writable `.htaccess` there runs code.
- `include` turns a file read into code through log poisoning or `php://filter`.
- **Safe path.** `realpath` returns `false` for a missing file: test for it, then `str_starts_with($real, $rootReal . DIRECTORY_SEPARATOR)`. `ZipArchive::extractTo`, `PharData`: each entry too.
