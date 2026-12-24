# file-access-scan: Python

- **Caps.** Django has no per-file byte cap: check `f.size`; `DATA_UPLOAD_MAX_NUMBER_FILES` counts; `FILE_UPLOAD_MAX_MEMORY_SIZE` is only a spill threshold. Starlette `request.form(max_files=, max_fields=)` has no byte cap: cap at the edge or count the stream. Flask `MAX_CONTENT_LENGTH`.
- **Client-controlled.** `f.content_type`, `UploadFile.filename`, `FileStorage.filename`.
- **Sniff.** `magic.from_buffer`, `filetype.guess`, `puremagic`.
- **Read sinks.** `open`, `send_file`, `FileResponse`, `Path.read_bytes`, `StaticFiles`.
- **Safe path.** `(ROOT / p).resolve().is_relative_to(ROOT)` with ROOT resolved; `safe_join`; `send_from_directory`. `os.path.join(root, "/etc/passwd")` returns the absolute path. `secure_filename` is for names and leaves overwrite.
- **Archives.** `tarfile.extractall(dest)` needs `filter="data"` (3.12, backported to 3.8.17, 3.9.17, 3.10.12, 3.11.4; default in 3.14). `zipfile` already strips `..`: only the bomb caps apply. `shutil.unpack_archive`.
- **Processors.** `Image.MAX_IMAGE_PIXELS = None` switches the guard off.
- **Mounts.** Django `static()` or `DEBUG` in production, Flask `static_folder='.'`, `MEDIA_URL` served by the app.
- **Disposition.** `FileResponse(f, as_attachment=True, filename=name)`.
