# file-access-scan: .NET

- **Caps.** Kestrel `MaxRequestBodySize`, `FormOptions.MultipartBodyLengthLimit`, `[RequestSizeLimit]`; IIS `maxAllowedContentLength`.
- **Client-controlled.** `IFormFile.ContentType`, `IFormFile.FileName`. **Sniff.** None built in: a byte table.
- **Read sinks.** `PhysicalFile`, `File.ReadAllBytes`, `OpenRead`, `new FileStream`.
- **Safe path.** `full = Path.GetFullPath(Path.Combine(root, p)); full.StartsWith(rootFull + Path.DirectorySeparatorChar, StringComparison.Ordinal)`. `Combine` with an absolute input drops the root.
- **Archives.** `ZipFile.ExtractToDirectory` guards; an `ExtractToFile(Path.Combine(dest, entry.FullName))` loop does not.
- **Mounts.** `UseStaticFiles` on the project root, `UseDirectoryBrowser`.
