---
name: file-access-scan
description: "Use when asked to check file uploads, downloads or file reads for security: file type and size, served content, archive extraction, path traversal, public buckets, signed links, who may download whose file."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: file-access-scan

The fault: an outsider chooses the bytes, name, type or size of a file the server keeps, or chooses which file the server reads.

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/file-access-scan.sh <root>`; its groups are numbered apart from the classes: 2 → §1 · 3 → §2 · 4 → §3, §4, §10 · 5 → §3 · 6 → §5 · 7 → §6 · 8 → §7 · 9 → §8 · 10 → §9, §15 · 10acl, 10b → §10 · 10c → §15 · 11, 12, 13 → §11 · 14 → §12, §13 · 15 → §14 · 16 → §16, §17. Group 1 lists the upload routes. `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Open the stack file for each stack found: [`node`](references/node.md), [`python`](references/python.md), [`go`](references/go.md), [`jvm`](references/jvm.md), [`ruby`](references/ruby.md), [`php`](references/php.md), [`dotnet`](references/dotnet.md). It names the caps, what the client controls, the byte sniffer and the safe-path call.
3. Read the whole function of each hit and trace the argument back to a route parameter, query, body, header, multipart field, model output (`llm-trust-scan`'s `completion-sources.txt`), or a **stored** value a user once gave (a saved file name, a `path` column). Group 11 is the work list for reads.

## Upload side

### 1. Type trusted from the client
CWE-434/646 · medium; high with §3. The accept decision, the stored extension or the served type comes from `mimetype` or the name, with no byte sniff before it. A polyglot passes a sniff, so §3's headers stay needed.

### 2. No size or count cap
CWE-770 · medium; high when buffered in memory before login. Find the cap on each upload route: parser option, decorator, framework or edge. Not caps: a memory threshold, `0`, `-1`, `Infinity`, a check after the body was read. No **count** cap is its own finding. A parser registered globally runs before auth.

### 3. Served from the app's origin
CWE-434/79 · high; critical when the server executes the file. A user file reachable from the app's origin without `nosniff` plus `attachment` (or a `sandbox` CSP). A subdomain sharing cookies is the same origin. Fix: private storage, served by a handler or another registrable domain.

### 4. Client filename in the path
CWE-22/73 · high; medium when the runtime base-names it. Traversal, or one user overwriting another's file. `basename` closes only the first. Fix: a generated key; the name lives in a column.

### 5. Executable or active extensions
CWE-434 · high; critical when the directory executes. Client extension kept (first or last segment), a deny-list, or `.svg .html .xml .phtml .phar .jspx .aspx .shtml .htaccess web.config` admitted. Check case, a trailing dot, `::$DATA`. Fix: extension from the sniffed type.

### 6. Archive extraction
CWE-22/409 · high; critical when an overwritten file later runs. An entry name reaches a path with no resolve-and-assert per entry; link entries are honoured; no cap on entry count and on bytes counted while streaming. 

### 7. Image, document and media processors
CWE-400/1395 · high with a guard off or no policy; medium when only the sandbox is missing. Pixel limit disabled; ImageMagick with no `policy.xml` (deny MVG, MSL, EPHEMERAL, URL, TEXT, PS, EPS, PDF, XPS); input format guessed instead of forced; run in the web process with network.

### 8. No malware scan
CWE-434 · medium, `[report-flagged]`. Files one person uploads and another receives. Fix: `quarantined → available` on the row, nothing served before, closed while the scanner is down.

### 9. Presigned upload
CWE-434/770 · medium; high with a client-chosen key. No size condition and no check at confirm, `Content-Type` unbound, or a lifetime of more than minutes. A presigned PUT cannot carry a range: use a POST policy, or read the object on confirm.

### 10. Private documents the public can read
CWE-732/200 · high; medium with random keys. (a) A public ACL. (b) **A public area**: no call says "public", but the prefix, bucket or static mount it writes to is. Resolve every 4a write to its store, then ask if the file is private (an ID, a receipt, an export). A public object that outlives its row counts. A logo is public on purpose.

## Read side

### 11. Path traversal and LFI
CWE-22/98 · high; critical when `.env` or keys are reachable, or the sink is `include`. A tainted value reaches a read without resolve **then** assert inside the root. Stripping `..` (13b) is itself a finding. Best fix: an opaque id mapped to a server-held path.

### 12. Symlinks out of the root
CWE-59/61 · high when users can plant links. The check is on the text only, and the tree came from a clone, a sync or an archive. Fix: `realpath` then assert, or open-time enforcement.

### 13. Static mount too wide
CWE-538/548 · critical when `.git`, `.env` or keys are reachable; else medium. Project root or upload folder mounted, dotfiles or listing on, nginx `location /static { alias …/static/; }` without its slash.

### 14. Download IDOR
CWE-639 · high; critical across tenants or without login. A record or object loaded by request id or key and sent with no owner, grant or tenant predicate. An unguessable id is not a check. **Signed-link apps:** the check lives where the link is minted, so read every minter. Two more doors: a file key or URL the client hands back to be stored on a row (15c), and a shared queue's export a confined member can download.

### 15. Signed GET link
CWE-639 · high with no authorization; low to medium for lifetime alone. A bearer token with no revocation. One label per link kind in the MAC: two lifetimes under one label make the long one real. Constant-time compare. Set `attachment` on the response.

### 16. Content-Disposition filename built by hand
CWE-113 · medium; low where CR/LF is rejected. A stored name placed in the header instead of the framework's helper.

### 17. Filesystem paths in errors
CWE-209/204 · low; medium when it completes §11. Exception text of a file sink sent back; 403 against 404 as an existence oracle.

## Not a finding

`sendFile(name, { root })`, `send_from_directory`, `os.Root`, storage that generates keys, when they guard **this** sink. An admin-only import lowers severity. A right fix decodes once, resolves, then asserts with the separator (`ROOT + sep`): several joins drop the root on an absolute input.

Shelled-out file names → `injection-scan`. Processors that fetch URLs → `ssrf-scan`. Bucket policy and proxy config → `iac-scan`. Versions → `deps-audit`, never a CVE from memory.

## Output

```
file-access-scan — lanes: Node/TS, edge (nginx)
1. src/files/files.controller.ts:58   [report-with-fix]  high · CWE-22 · A01:2025
   §11 — sendFile(join(FILES, req.query.name)), no resolve and assert.
   Probe: ?name=../../.env → 200. Fix: sendFile(name, { root: FILES }).
Class coverage: §1 checked (4 hits → 0) · §9 N/A (no presign call) · … all seventeen
```

`[report-flagged]` marks a fix that is a design call. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. §10 and §15 are `N/A` only when 10b and 10c are empty too. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
