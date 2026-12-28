# file-access-scan: .NET

- **Caps.** Kestrel `MaxRequestBodySize`, `FormOptions.MultipartBodyLengthLimit`, `[RequestSizeLimit]`; IIS `maxAllowedContentLength`. No sniffer built in.
- **Safe path.** `Path.Combine` with an absolute input drops the root: `GetFullPath`, then `StartsWith(root + Path.DirectorySeparatorChar, StringComparison.Ordinal)`.
- **Archives.** `ZipFile.ExtractToDirectory` guards; an `ExtractToFile(Path.Combine(dest, entry.FullName))` loop does not.
