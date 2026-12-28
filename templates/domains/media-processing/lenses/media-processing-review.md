# Media processing review lens: domain `media-processing`

Read by `@security-auditor` on top of its own review. Scan, size and storage of the upload itself belong to the file-upload lens. Find the worker's image, start flags and tool settings even when the diff does not touch them: they decide half of these answers. **!** blocks the merge.

- **!** Does it decode or **probe** on the request, or in the API process?
- **!** Can this process reach the network, credentials or other files? Who kills it at its limits?
- **!** Which bytes prove the format? Is the decoder told it, or left to guess?
- **!** What stops a small file that unpacks to gigabytes, before memory is taken?
- **!** ffmpeg without protocol and demuxer limits? ImageMagick without a deny-first policy **inside the image**?
- **!** Does user text reach a shell string, a file name or a filter?
- **!** Does location data survive in any output, video too?
- **!** Is raw SVG or the untouched original served?
- **!** Is the output public, or its key or job shared between tenants with the same file?
- Can the request choose sizes or how many?
- What does a second run do? A crash half way? Is a job killed for a limit retried?
- Are variants and CDN copies deleted with their source?

sharp drops metadata and has a pixel limit unless told otherwise. Your own build-time assets are not untrusted. A managed service owns its sandbox, not your keys and URLs.
