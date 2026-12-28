---
description: "Audits image and video processing (thumbnails, resizing, transcoding, sharp, ffmpeg, ImageMagick), or why workers run out of memory: decoding on the request, bomb files, unsafe tool settings, leaked GPS, raw SVG. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-media-pipeline [<pipeline or path>]

Finds what a hostile or simply large file can do to your servers and users. Reads code and settings; never decodes a sample and never touches storage.

Find every call to a decoder (`sharp`, `vips`, `ffmpeg`, `ffprobe`, `convert`, `magick`, `gm`, `Pillow`, `MiniMagick`, `exiftool`) with what leads to it and what follows: upload completion, queue, worker image and start flags, `policy.xml`, storage keys, URL signing. Follow one file from the user's hand to another user's screen. Then put each question to every call: a safe image path says nothing about the video path. A finding falls only to a quoted worker flag, a policy file copied into the image, or the library's default at the locked version; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**Where it runs**
- W1 ! Decode, probe or resize in the API process or on the request, also on first view, in an image proxy or a page render?
- W2 ! Can the decoder reach the network, the metadata address, other tenants' files or wide credentials? Root, or a writable disk? The deployed manifest answers, not a comment.
- W3 Memory, CPU and wall time limited outside the tool? A killed job retried for ever? Scratch space cleaned?
- W4 Tool or base image unpinned, or old enough for a known fault?

**What gets in**
- N1 ! Format taken from `mimetype`, the extension or the storage object's content type?
- N2 ! Is a bomb stopped before decoding: pixels, sides, frames times pixels, duration? What if the header lies or a value is missing?
- N3 ! ImageMagick: a policy that denies by default, really present in the image? A user's file name passed, where `msl:`, `url:` or `@file` has a meaning?
- N4 ! ffmpeg: protocols and demuxers limited? Can an `.m3u8`, `concat` or subtitle file open local paths or addresses?
- N5 ! A shell string built with a name, size or filter from the user?
- N6 Source from a URL the user gave: who checks where it points?

**What comes out**
- O1 ! GPS or other metadata left in any output: `withMetadata`, `keepExif`, ffmpeg without `-map_metadata -1`, copied streams, the original offered for download?
- O2 ! User SVG, HTML or PDF served from the app's origin as it came?
- O3 ! The original returned as a variant when encoding fails or the format is already "right"?
- O4 Sizes, quality or number of variants from the request with no fixed list?
- O5 Orientation, transparency, colour profile or animation lost?

**Whose it is**
- T1 ! Output public, permanent, or under a key without the tenant? Ownership checked before signing?
- T2 ! Job or result found by the file's hash alone, so two tenants share one?
- T3 Do repeated events encode again, or race on one key? Does a half-finished set show as ready?
- T4 When the source is deleted, do variants and CDN copies go too?
- T5 Can one tenant fill the queue?

## Report

```
## /audit-media-pipeline: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<pipelines>   tools=<name version>   <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <W1 … T5 | other>  <the file sent, what happens, to whom>. Fix: <in the project's own worker or setting>. Verify: <test file and expected refusal>
Unconfirmed: <path:line>  <class>  <what is open> · <check that settles it>
Classes: W1 <found n | looked, none | N/A why> … T5 · other <n>
## What to do next
```

A line per finding, low ones too, worst first; a missing guard is anchored at the decoder call that needs it. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file or the worker's manifest not read.
