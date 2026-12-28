# file-access-scan: Node and TypeScript

- **Caps.** `multer`, `busboy`, `formidable` `limits`; `@fastify/multipart` `limits` (busboy leaves `fields` and `parts` open by default). A JSON body with base64 is an upload too. Nest on Fastify has no built-in interceptor: read the project's own `req.file()` / `req.parts()`. Nest interceptors run after guards; `addContentTypeParser` and `app.use(multer…)` run before.
- **Names.** `file.filename` is the stored name: read the `filename:` callback. multer and busboy base-name the client name unless `preservePath: true`. `originalname.split('.')[1]` passes `a.jpg.php`.
- **Sniff.** `fileTypeFromBuffer`; Nest `FileTypeValidator` only where the installed version reads bytes (older ones compare the header).
- **Safe path.** `res.sendFile(name, { root: ROOT })` rejects `..` itself; else `path.resolve`, then `startsWith(ROOT + path.sep)`, and `fs.realpath` again for links. `path.join` keeps the root on an absolute input, `path.resolve` does not.
- **Processors.** `sharp(x, { limitInputPixels: false })`; `spawn('convert', [...])` with no policy: force `png:` or ffmpeg `-f mp4`.
- **Presign.** `createPresignedPost` with `['content-length-range', 1, max]` and `['eq', '$Content-Type', t]`; `getSignedUrl(PutObjectCommand)` cannot carry a range. GCS: `x-goog-content-length-range` header. Azure SAS: no size condition, so check on confirm.
