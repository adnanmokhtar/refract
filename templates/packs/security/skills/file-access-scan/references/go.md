# file-access-scan: Go

- **Caps.** `http.MaxBytesReader(w, r.Body, N)`. `ParseMultipartForm(n)` is a memory threshold, the rest spills to disk.
- **Client-controlled.** `FileHeader.Filename` (base-named since 1.17), its `Content-Type`. **Sniff.** `http.DetectContentType`.
- **Read sinks.** `os.Open`, `os.ReadFile`, `http.ServeFile(w, r, name)` (guards the URL path, not `name`), Gin `c.File`, `c.FileAttachment`.
- **Safe path.** `os.OpenRoot(ROOT)` then `root.Open(p)` (1.24, refuses link escapes); else `filepath.IsLocal(p)` before `Join`.
- **Archives.** `archive/zip`, `archive/tar` loops: `IsLocal` per name.
- **Mounts.** `http.FileServer(http.Dir("."))` serves dotfiles, links and a listing.
- **Disposition.** `mime.FormatMediaType("attachment", params)`.
