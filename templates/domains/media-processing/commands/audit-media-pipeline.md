---
description: "Use when asked to audit, review or check image or video processing (thumbnails, resizing, transcoding, sharp, ffmpeg, ImageMagick), or why workers run out of memory. Finds decoding on the request, bomb files, unsafe tool settings, leaked GPS, raw SVG and public media. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-media-pipeline [<pipeline or path>]

Finds what a hostile or simply large file can do to your servers and users. Reads code and settings; never decodes a sample and never touches storage.

## How to run

1. **Scope.** Every call to a decoder (`sharp`, `vips`, `ffmpeg`, `ffprobe`, `convert`, `magick`, `gm`, `Pillow`, `MiniMagick`, `exiftool`), with what leads to it and what follows: upload completion, queue, worker image and its start flags, `policy.xml`, storage keys, URL signing. Count the files.
2. **Read every file whole, freely, first.** Note everything wrong with `path:line`. Follow one file from the user's hand to another user's screen.
3. **Then put each question below to every decoder call**, for what you did not see. A safe image path says nothing about the video path.
4. **Refute.** Drop a note only when you can quote what makes it right: worker flags, policy file copied into the image, library default at the locked version. In doubt it stays, as `Unconfirmed`.
5. **Print everything that stands**, then ask: what else is wrong that no question named?

## The questions

**!** blocker. *Safe* is what clears it.

**Where it runs**
- W1 ! Does any decode, probe or resize run in the API process or on the request? Also on first view, in an image proxy or a page render?
- W2 ! Can the decoder reach the network, the metadata address, other tenants' files or wide credentials? Is it root, or the disk writable? *Safe:* flags in the deployed manifest, not in a comment.
- W3 Are memory, CPU and wall time limited outside the tool? Is a killed job retried for ever? Is scratch space cleaned?
- W4 Is the tool or base image unpinned, or old enough for a known fault?

**What gets in**
- N1 ! Is the format taken from `mimetype`, the extension or the storage object's content type? *Safe:* leading bytes against an allowlist, and that format forced on the decoder.
- N2 ! Is a bomb stopped before decoding: pixels, sides, frames times pixels, duration? What if the header lies or a value is missing?
- N3 ! ImageMagick: is there a policy that denies by default, really present in the image? Is a user's file name passed, where `msl:`, `url:` or `@file` has a meaning?
- N4 ! ffmpeg: are protocols and demuxers limited? Can an `.m3u8`, `concat` or subtitle file open local paths or addresses?
- N5 ! Is a shell string built with a name, size or filter from the user?
- N6 Does the source come from a URL the user gave? Who checks where it points (SSRF)?

**What comes out**
- O1 ! Is GPS or other metadata left in any output: `withMetadata`, `keepExif`, ffmpeg without `-map_metadata -1`, copied streams, the original offered for download?
- O2 ! Is user SVG, HTML or PDF served from the app's origin as it came?
- O3 ! Is the original returned as a variant when encoding fails or the format is already "right"?
- O4 Do sizes, quality or the number of variants come from the request with no fixed list?
- O5 Are orientation, transparency, colour profile or animation lost, so that the picture is wrong?

**Whose it is**
- T1 ! Is the output public, permanent, or under a key without the tenant? Is ownership checked before signing?
- T2 ! Is the job or result found by the file's hash alone, so two tenants share one? *Safe:* tenant in the unique key.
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

Every confirmed finding has its own line, low ones too, worst first, each complete by itself. A missing guard is anchored at the decoder call that needs it. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file or the worker's manifest not read.
