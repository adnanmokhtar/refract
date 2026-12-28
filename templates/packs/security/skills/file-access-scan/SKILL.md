---
name: file-access-scan
description: "Checks file uploads, downloads and file reads for security: type and size checks, path traversal, archive extraction, public buckets, signed links, who may download whose file. Not for a processor that fetches an address (ssrf-scan)."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: file-access-scan

An outsider chooses the bytes, name, type or size of a file the server keeps, or chooses which file the server reads.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/file-access-scan.sh <root>`; its groups are numbered apart from the classes: 2 → §1 · 3 → §2 · 4 → §3, §4, §10 · 5 → §3 · 6 → §5 · 7 → §6 · 8 → §7 · 9 → §8 · 10 → §9, §15 · 10acl, 10b → §10 · 10c → §15 · 11, 12, 13 → §11 · 14 → §12, §13 · 15 → §14 · 16 → §16, §17. Group 1 lists the upload routes, group 11 is the work list for reads. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

Open the stack file for each stack found: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md). A **stored** value a user once gave (a saved file name, a `path` column) and model output are input too.

## Upload side

1. **Type trusted from the client**, with no byte sniff before the decision. A polyglot passes a sniff, so §3's headers stay needed.
2. **No size or count cap.** Not caps: a memory threshold, `0`, `-1`, `Infinity`, a check after the body was read. No **count** cap is its own finding. A parser registered globally runs before auth: high.
3. **Served from the app's origin** without `nosniff` plus `attachment` (or a `sandbox` CSP). A subdomain sharing cookies is the same origin.
4. **Client filename in the path:** traversal, or one user overwriting another's file. `basename` closes only the first.
5. **Executable or active extensions:** a deny-list, or `.svg .html .xml .phtml .phar .jspx .shtml .htaccess web.config` admitted. Check case, a trailing dot, `::$DATA`.
6. **Archive extraction:** no resolve-and-assert per entry, link entries honoured, no cap on entry count and on bytes counted while streaming.
7. **Processors:** pixel limit off; ImageMagick with no `policy.xml` (deny MVG, MSL, EPHEMERAL, URL, TEXT, PS, EPS, PDF, XPS); input format guessed instead of forced.
8. **No malware scan**, `[report-flagged]`: files one person uploads and another receives. Nothing served before the scan, closed while the scanner is down.
9. **Presigned upload:** a presigned PUT cannot carry a size range: use a POST policy, or read the object on confirm.
10. **Private documents the public can read.** (a) A public ACL. (b) **A public area:** no call says "public", but the prefix, bucket or static mount it writes to is. Resolve every 4a write to its store, then ask if the file is private (an ID, a receipt, an export). A public object that outlives its row counts. A logo is public on purpose.

## Read side

11. **Path traversal and LFI:** resolve, **then** assert inside the root with the separator (`ROOT + sep`); decode once. Several joins drop the root on an absolute input. Stripping `..` (13b) is itself a finding. Best fix: an opaque id mapped to a server-held path.
12. **Symlinks out of the root:** the check is on the text only, and the tree came from a clone, a sync or an archive. `realpath`, then assert.
13. **Static mount too wide:** project root or upload folder, dotfiles, nginx `location /static { alias …/static/; }` without its slash.
14. **Download IDOR.** An unguessable id is not a check. **Signed-link apps:** the check lives where the link is minted, so read every minter. Two more doors: a file key or URL the client hands back to be stored on a row (15c), and a shared queue's export a confined member can download.
15. **Signed GET link:** one label per link kind in the MAC: two lifetimes under one label make the long one real.
16. **Content-Disposition filename built by hand.**
17. **Filesystem paths in errors.**

Not a finding: `sendFile(name, { root })`, `send_from_directory`, `os.Root`, storage that generates keys, when they guard **this** sink. Versions → `deps-audit`, never a CVE from memory.

## Output

```
file-access-scan — lanes: Node/TS, edge (nginx)
1. src/files/files.controller.ts:58   [report-with-fix]  high · CWE-22 · A01:2025
   §11 — sendFile(join(FILES, req.query.name)), no resolve and assert.
   Probe: ?name=../../.env → 200. Fix: sendFile(name, { root: FILES }).
Class coverage: §1 checked (4 hits → 0) · §9 N/A (no presign call) · … all seventeen
```

`[report-flagged]` marks a fix that is a design call. §10 and §15 are `N/A` only when 10b and 10c are empty too. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
