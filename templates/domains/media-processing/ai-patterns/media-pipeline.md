---
name: media-pipeline
description: "Pattern: Media pipeline (validated, sandboxed async transcode, bounded, signed delivery)"
kind: ai-pattern
---

# Pattern: Media pipeline (validated, sandboxed async transcode, bounded, signed delivery)

For decoding images, audio or video that users supplied. A file you store and never decode is the file-upload domain. With a managed transcoding service, keep the job key, private storage and signed delivery.

1. **Request**: the source is the session's tenant's; queue limit per tenant; create or find the job by unique `(tenant_id, source_sha256, variant_list_version)`; return its id.
2. **Worker**: sniff, probe, decide, encode each size, upload, mark ready. Output names come from the same key, so a second run overwrites equal files. A job killed for a limit is failed with its reason, not retried.
3. **Delivery**: ownership check, then a signed URL (`THR-TOKEN-TTL`).

**Images** (sharp): set `limitInputPixels` yourself; `animated: true` multiplies pixels by frames; `.rotate()` applies the orientation before it is dropped; no metadata is written unless asked. sharp runs inside your process, so it needs the worker's own container limits. SVG is drawn to pixels in the worker, or sanitised and served from another origin.

**Video**, by argument list, never a shell string:

```ts
const input = ['-protocol_whitelist', 'file', '-format_whitelist', 'mov,mp4,m4a,3gp,3g2,mj2,matroska,webm'];
await sandbox.run('ffprobe', [...input, '-v', 'error', '-select_streams', 'v:0',
  '-show_entries', 'stream=width,height:format=duration', '-of', 'json', file]);  // strings; missing is refused
await sandbox.run('ffmpeg', [...input, '-i', file, '-map_metadata', '-1', '-frames:v', '1', '-vf', `scale=${w}:-2`, '-y', out]);
```

- `file` must stay in the protocol list or ffmpeg cannot open its input. It also lets a crafted playlist read local files, which is why the demuxers are limited and the process sees only its scratch folder.
- A full transcode adds `-t`, `-fs` (length and size of the output) and `-map_chapters -1`. ffmpeg copies location tags unless `-map_metadata -1` is given.

**ImageMagick, only if you must**: `policy.xml` with `delegate` and `coder` `rights="none" pattern="*"`, then `read | write` for `{JPEG,PNG,WEBP,GIF}`, `path` none for `@*`, and resource limits on memory, time, **width and height** (`area` only spills to disk). Check it inside the shipped image with `magick identify -list policy`: a file in the wrong folder is ignored silently.

Pin tool and image versions and update them quickly: decoder faults are frequent.

Prove: a small PNG declaring enormous sides; a playlist renamed `clip.mp4` that points at a local file and an address; HTML renamed `cat.jpg`; a phone picture **and clip** with GPS, checked with `exiftool`; the same file from two tenants makes two jobs with no shared id or URL.
