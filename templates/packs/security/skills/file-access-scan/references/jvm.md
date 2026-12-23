# file-access-scan: Java and Kotlin

- **Caps.** Spring `max-file-size` and `max-request-size` default to 1 MB and 10 MB: missing is fine, `-1` is the finding.
- **Client-controlled.** `getContentType()`, `getOriginalFilename()`. **Sniff.** Tika `detect(stream)`.
- **Read sinks.** `Files.readAllBytes`, `newInputStream`, `new File(base, p)`, `FileSystemResource`, `UrlResource`.
- **Safe path.** `p = base.resolve(user).normalize(); p.startsWith(base)`, then `toRealPath()` and check again. `resolve` with an absolute input drops the base.
- **Archives.** `ZipInputStream`, `ZipFile`, Commons Compress: resolve and assert each entry before a byte is written.
- **Disposition.** `ContentDisposition.attachment().filename(name, UTF_8).build()`.
