# file-access-scan: PHP and Laravel

- **Caps.** `upload_max_filesize`, `post_max_size`, `max_file_uploads`; Laravel `'file' => 'max:<KB>'`.
- **Client-controlled.** `$_FILES[…]['type']`, `getClientMimeType()`, `getClientOriginalExtension()`, `getClientOriginalName()`. PHP base-names `['name']`. **Sniff.** `finfo_file`; Laravel `mimes:` and `mimetypes:` read the content.
- **Served from the app.** `storage:link`, `public_path()`; PHP-FPM or a writable `.htaccess` there runs code.
- **Read sinks.** `include` / `require` (LFI turns into code through log poisoning, `php://filter`), `file_get_contents`, `readfile`, `fopen`, `Storage::download`, `response()->download`.
- **Safe path.** `$real = realpath($root.'/'.$p); $real !== false && str_starts_with($real, $rootReal . DIRECTORY_SEPARATOR)`.
- **Archives.** `ZipArchive::extractTo`, `PharData`.
- **Disposition.** `response()->download($path, $name)`.
