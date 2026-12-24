# Media processing review lens: domain `media-processing`

> **Who reads this.** `@security-auditor`, when its brief names `lens: .claude/lenses/media-processing-review.md`. It adds to the reader's own review. Scan, size and storage of the upload itself belong to the file-upload lens.

Read the changed files whole and note everything wrong. Then find the worker's image, start flags and tool settings, even when the diff does not touch them: they decide half of these answers. Put each question to every changed decoder call. **!** blocks the merge.

- ! Does it decode or probe on the request, or in the API process?
- ! Can this process reach the network, credentials or other files? Who kills it at its limits?
- ! Which bytes prove the format? Is the decoder told that format, or left to guess?
- ! What stops a small file that unpacks to gigabytes, before memory is taken?
- ! Does ffmpeg run without protocol and demuxer limits, or ImageMagick without a deny-first policy inside the image?
- ! Does user text reach a shell string, a file name or a filter?
- ! Does location data survive in any output, video too?
- ! Is raw SVG or the untouched original served?
- ! Is the output public, or its key or job shared between tenants with the same file?
- Can the request choose sizes or how many?
- What does a second run do? A crash half way?
- What does the user see for a refused file?
- Are variants deleted with their source?

## Refute

Drop it when you can quote the worker flag, policy file, or library default at the locked version (sharp drops metadata and has a pixel limit unless told otherwise). "Users upload small files" and "it works in staging" clear nothing. Your own build-time assets are not untrusted. A managed service owns its sandbox, not your keys and URLs. Still open: Unconfirmed, with the file that settles it. Print every finding; note each question `found` or `looked, none`.
