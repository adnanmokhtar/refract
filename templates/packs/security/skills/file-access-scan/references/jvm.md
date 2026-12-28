# file-access-scan: Java and Kotlin

- **Caps.** Spring `max-file-size` and `max-request-size` default to 1 MB and 10 MB: missing is fine, `-1` is the finding.
- Sniff: Tika `detect(stream)`.
- **Safe path.** `resolve` with an absolute input drops the base: `normalize()`, `startsWith(base)`, then `toRealPath()` and check again. Each archive entry too, before a byte is written.
- Disposition: `ContentDisposition.attachment().filename(name, UTF_8)`.
