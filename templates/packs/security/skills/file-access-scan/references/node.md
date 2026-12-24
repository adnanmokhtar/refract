# file-access-scan: Node and TypeScript

- **Caps.** `multer({ limits: { fileSize, files, fields, parts } })`; `busboy` / `formidable` `limits`, `maxFileSize`, `maxFiles`; `@fastify/multipart` `limits` with `fieldSize`, `headerPairs` (busboy leaves `fields` and `parts` open by default); Nest `FileInterceptor(…, { limits })`, `MaxFileSizeValidator`; body-parser `limit`. A JSON body with base64 is an upload too. Nest on Fastify has no built-in interceptor: read the project's own `req.file()` / `req.parts()`. Nest interceptors run after guards; `addContentTypeParser` and `app.use(multer…)` run before.
- **Client-controlled.** `file.mimetype`, `file.originalname`. `file.filename` is the stored name: read the `filename:` callback. multer and busboy base-name the client name unless `preservePath: true`.
- **Sniff.** `fileTypeFromBuffer`; a byte table (`0x89 0x50 0x4E 0x47`, `%PDF-`); Nest `FileTypeValidator` only where the installed version reads bytes (older ones compare the header).
- **Extension trap.** `originalname.split('.')[1]` passes `a.jpg.php`.
- **Read sinks.** `res.sendFile`, `res.download`, `createReadStream`, `reply.send(stream)`, `StreamableFile`, a wrapper's `open(row.filePath)`.
- **Safe path.** `abs = path.resolve(ROOT, p); abs.startsWith(ROOT + path.sep)`; `fs.realpath` and assert again for links; `res.sendFile(name, { root: ROOT })` rejects `..` itself. `path.join` keeps the root on an absolute input, `path.resolve` does not.
- **Archives.** `adm-zip`, `unzipper`, `yauzl`, `extract-zip`, `decompress`, `tar`.
- **Processors.** `sharp(x, { limitInputPixels: false })`; `spawn('convert', [...])` with no policy: force `png:` or ffmpeg `-f mp4`.
- **Presign.** `createPresignedPost` with `['content-length-range', 1, max]` and `['eq', '$Content-Type', t]`; `getSignedUrl(PutObjectCommand)` cannot carry a range. GCS: `x-goog-content-length-range` header. Azure SAS: no size condition, so check on confirm.
- **Disposition.** `res.attachment(name)`.
