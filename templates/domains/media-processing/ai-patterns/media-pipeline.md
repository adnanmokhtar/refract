---
name: media-pipeline
description: "Pattern: Media pipeline (validated, sandboxed async transcode, bounded, signed delivery)"
kind: ai-pattern
---

# Pattern: Media pipeline (validated, sandboxed async transcode, bounded, signed delivery)

**Use it** when you decode images, audio or video that users supplied: thumbnails, posters, conversions.

**Not** for storing and returning a file you never decode (file-upload domain), or your own assets at build time. With a managed transcoding service, keep the job key, private storage and signed delivery; the service owns the sandbox.

## Shape

1. **Request**: check the source belongs to the session's tenant, apply the tenant's queue limit, create or find the job by `(tenant_id, source_sha256, variant_list_version)` with a unique key, return its id.
2. **Worker**: sniff, probe, decide, encode each size, upload, mark ready. Output names come from the same key, so a second run overwrites equal files.
3. **Delivery**: ownership check, then a signed URL.

## Example: probe, then encode with limits

Adapt to the project's own sandbox and queue.

```ts
const INPUT = { jpg: 'image', png: 'image', webp: 'image', mp4: 'mov', webm: 'matroska' } as const;

async function makePoster(file: string, out: string, size: Size) {
  const kind = await sniff(file);                       // magic bytes, not name or Content-Type
  if (!(kind in INPUT)) throw new UnsupportedMedia(kind); // SVG, HTML and playlists end here

  if (INPUT[kind] === 'image') {
    const opts = { limitInputPixels: LIMITS.pixels, animated: false }; // one frame only
    await sharp(file, opts)
      .rotate()                                         // apply orientation, then it is dropped
      .resize(size.w, size.h, { fit: 'inside', withoutEnlargement: true })
      .webp().toFile(out);                              // sharp writes no metadata unless asked
    return;
  }

  // The tool sees one folder, no network, no secrets; the sandbox kills it at its limits.
  const input = ['-protocol_whitelist', 'file', '-format_whitelist', 'mov,mp4,m4a,3gp,3g2,mj2,matroska,webm'];
  const p = await sandbox.run('ffprobe', [...input, '-v', 'error', '-select_streams', 'v:0',
    '-show_entries', 'stream=width,height:format=duration', '-of', 'json', file]);
  assertWithinLimits(p);                                // strings, and may be missing: missing is refused
  await sandbox.run('ffmpeg', [...input, '-i', file,
    '-map_metadata', '-1', '-frames:v', '1', '-vf', `scale=${size.w}:-2`, '-y', out]);
}
```

- `file` must stay in the protocol list or ffmpeg cannot open its input. It also lets a crafted playlist read local files, which is why the demuxers are limited and the process sees only its scratch folder.
- For a full transcode add `-t` and `-fs` (length and size of the output) and `-map_chapters -1`. ffmpeg copies location tags unless `-map_metadata -1` is given.
- sharp has a default pixel limit; set your own. Reading an animation (`animated: true`) multiplies pixels by frames.
- sharp runs inside your process: it needs the worker's own container limits.

## ImageMagick, only if you must

```xml
<policymap>
  <policy domain="delegate" rights="none" pattern="*"/>
  <policy domain="coder" rights="none" pattern="*"/>
  <policy domain="coder" rights="read | write" pattern="{JPEG,PNG,WEBP,GIF}"/>
  <policy domain="path" rights="none" pattern="@*"/>
  <policy domain="resource" name="memory" value="512MiB"/>
  <policy domain="resource" name="width" value="10KP"/>  <!-- refuses; "area" only spills to disk -->
  <policy domain="resource" name="height" value="10KP"/>
  <policy domain="resource" name="time" value="60"/>
</policymap>
```

Check it inside the shipped image with `magick identify -list policy`: a file in the wrong folder is ignored silently.

## Prove it

- A small PNG declaring enormous sides: refused, memory flat.
- A playlist renamed `clip.mp4` that points at a local file and at an address: refused, no request leaves.
- HTML or SVG renamed `cat.jpg`: refused.
- A phone picture and a phone clip with GPS: none in any output (`exiftool`).
- The same job twice: one set of files. The same file from two tenants: two jobs, no shared id or URL.
