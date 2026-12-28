# file-access-scan: Go

- **Caps.** `http.MaxBytesReader`. `ParseMultipartForm(n)` is a memory threshold, the rest spills to disk.
- `FileHeader.Filename` is base-named since 1.17. Sniff: `http.DetectContentType`.
- `http.ServeFile(w, r, name)` guards the URL path, not `name`.
- **Safe path.** `os.OpenRoot(ROOT)` then `root.Open(p)` (1.24, refuses link escapes); else `filepath.IsLocal(p)` before `Join`, archive names too.
- `http.FileServer(http.Dir("."))` serves dotfiles, links and a listing. Disposition: `mime.FormatMediaType`.
