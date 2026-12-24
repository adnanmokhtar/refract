#!/usr/bin/env bash
# file-access-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash file-access-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
# Not sinks: vendored/built code, docs, lockfiles, tests/mocks/snapshots, tooling scripts, i18n catalogs and
# Refract's own trees (ai/ audits and design canvases, .claude/). Drop a glob only when the app serves or runs from it.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/.git/**' -g '!**/*.min.js'
   -g '!**/*.{md,mdx,lock,snap}' -g '!**/*-lock.{json,yaml}' -g '!**/{test,tests,__tests__,__mocks__,__snapshots__,e2e,scripts}/**'
   -g '!**/*.{spec,test,mock}.*' -g '!**/*.e2e-spec.*' -g '!**/{i18n,locales}/**' -g '!ai/**' -g '!.claude/**')

# 1. Upload entry points — the upload universe (§1–§10 judge these files). Project-named interceptors
#    (`AppFileInterceptor`), Fastify `req.file()/parts()`, and JSON/base64 bodies (`data:<mime>;base64,`) count.
h 1 'upload entry points (every other upload group is judged against these)'
rg -n --pcre2 '\b(multer|busboy|formidable|fastify/multipart|\w*FileInterceptor|\w*FilesInterceptor|UploadedFiles?|UploadFile|FormFile|MultipartForm|ParseMultipartForm|MultipartFile|IFormFile|has_(one|many)_attached|mount_uploader|Shrine|hasFile|getClientOriginalName)\b|request\.(FILES|files)\b|@RequestPart|\$_FILES|\b(request|req)\.(file|files|parts|saveRequestFiles)\(|Buffer\.from\([^\n]*,\s*["\x27]base64["\x27]|\bb64decode\(|Base64\.getDecoder|\bdata:[^"\x27\s]*;base64' "${X[@]}" .

# 2. Type decided from the client (§1) — minus files that sniff bytes (a library, or a hand-written magic table).
h 2a 'type decided from the client'
rg -n --pcre2 '\.(mimetype|content_type|ContentType)\b|\b(getContentType|getClientMimeType|getClientOriginalExtension)\s*\(|Header\.Get\("Content-Type"\)|\$_FILES[^\n]*\[["\x27]type["\x27]\]' "${X[@]}" .
h 2b 'files that sniff bytes (2a minus 2b is the work list)'
rg -l --pcre2 '\b(fileTypeFromBuffer|fileTypeFromFile|fileTypeFromStream|from_buffer|filetype\.guess|puremagic|DetectContentType|Tika|finfo_open|finfo_file|mime_content_type|determine_mime_type)\b|Marcel::MimeType|["\x27](file-type|magic-bytes\.js)["\x27]|0x89\s*,\s*0x50\s*,\s*0x4[eE]\s*,\s*0x47|0x25\s*,\s*0x50\s*,\s*0x44\s*,\s*0x46|0x[fF]{2}\s*,\s*0x[dD]8\s*,\s*0x[fF]{2}|["\x27](%PDF-|GIF8|ftyp)|\\x89PNG|\b(detect|sniff)\w*(Image|Mime|Type|Pdf|Signature)\b' "${X[@]}" .

# 3. Size and count caps (§2) — each upload route in grep 1 needs one on its path. Pagination `limit: 20` is not one.
h 3 'size and count caps'
rg -n --hidden --pcre2 '\b(fileSize|maxFileSize|maxFiles|maxTotalFileSize|MAX_CONTENT_LENGTH|MAX_FORM_MEMORY_SIZE|MAX_FORM_PARTS|DATA_UPLOAD_MAX_MEMORY_SIZE|DATA_UPLOAD_MAX_NUMBER_FILES|FILE_UPLOAD_MAX_MEMORY_SIZE|max_files|max_part_size|MaxBytesReader|ParseMultipartForm|MaxRequestBodySize|MultipartBodyLengthLimit|RequestSizeLimit|RequestFormLimits|maxAllowedContentLength|client_max_body_size|upload_max_filesize|post_max_size|max_file_uploads|multipart_part_limit|size_range|validate_max_size|bodyLimit|MaxFileSizeValidator|fieldSize|headerPairs)\b|\blimits\s*:\s*\{(?!\s*(cpu|memory|ephemeral))|max-(file|request)-size|proxy-body-size|\blimit\s*:\s*["\x27]\d+\s*[kmg]?b\b|["\x27|]max:\d' "${X[@]}" .

# 4. Where uploads land (§3, §4, §10) — every write CALL, wrappers included (`storage.put(`, `stores.public.put(`) —
#    and the client name reaching a path. Read the second line's hits into the first's calls. Browser code is out of
#    the write grep: a client `uploadFile()` hands bytes to the server's door, which is the line to read.
h 4a 'where uploads are written'
rg -n --pcre2 '\b(new\s+PutObjectCommand|(Put|Upload)Object\w*|put_object|upload_fileobj|upload(Data|Stream|File)|storeAs|storePublicly\w*|putFileAs|move_uploaded_file|transferTo|SaveUploadedFile|CopyToAsync|writeFile|writeFileSync|createWriteStream|os\.Create)\s*\(|\b(upload_to|MEDIA_ROOT|store_dir)\b|->(store|storeAs|storePublicly)\(|\b(dest|destination)\s*:\s*(["\x27\x60]|[^,}\n]*\b(upload|dir|path|tmp|storage|root)\w*)|\b\w*([Ss]torage|[Ss]tores?|[Bb]ucket|[Dd]isk|[Ss]3|[Bb]lob)\w*(\.\w+)?\.(put|upload|save|store|write)(Object|File|Stream|As)?\s*\(' "${X[@]}" -g '!**/*.{tsx,jsx,vue,svelte}' -g '!**/{web,frontend,client}/src/**' .
h 4b 'the client'\''s file name read'
rg -n --pcre2 '\b(originalname|originalName|original_filename|getOriginalFilename|getClientOriginalName|FileName|Filename)\b|\b(file|f|upload|uploaded_file|image|avatar|attachment)\.filename\b|\$_FILES[^\n]*\[["\x27]name["\x27]\]' "${X[@]}" .

# 5. Uploads under a webroot / app origin (§3) — and the serving headers that would contain them.
h 5a 'uploads under a web root or the app'\''s origin'
rg -n --pcre2 '(public|static|wwwroot|webroot|htdocs|public_html|assets)/(uploads?|files|media|attachments|avatars)\b|["\x27](public|static|wwwroot|webroot|htdocs|public_html)["\x27]\s*,\s*["\x27](uploads?|files|media|attachments|avatars)["\x27]|useStaticAssets\(|static\(\s*settings\.MEDIA_URL|storage:link|\bpublic_path\(|express\.static\([^)]*(upload|media|files)|StaticFiles\([^)]*(upload|media)' "${X[@]}" .
h 5b 'serving headers that contain them'
rg -n -i --pcre2 'nosniff|content-disposition|as_attachment|res\.attachment|ResponseContentDisposition|attachment;|sandbox' "${X[@]}" .

# 6. Extension handling (§5) — first-segment / client extension, deny-lists, SVG/HTML accepted, handler re-wiring.
#    6a splits a NAME, never a decimal (`String(v).split('.')[1]`) or a JWT (`token.split('.')[1]`).
h 6a 'extension taken from a name'
rg -n --pcre2 '\b\w*([Nn]ame|[Ff]ile|[Pp]ath|[Uu]pload|[Kk]ey)\w*(\(\))?\.split\(\s*["\x27]\.["\x27]\s*\)\s*(\[\s*1\s*\]|\.pop\(\))|\b(extname|splitext|getExtension|getClientOriginalExtension|pathinfo)\s*\(|filepath\.Ext\(|File\.extname\(' "${X[@]}" .
h 6b 'deny-lists, SVG and HTML accepted'
rg -n -i --pcre2 '\b(black_?list|block_?list|deny_?list|forbidden|disallowed|blocked)\w*\s*[:=][^\n]*\b(php|exe|jsp|sh|bat|js|html?)\b|image/svg\+xml|["\x27]\.?(svg|html?|phtml|phar|php\d?|jspx?|aspx?)["\x27]' "${X[@]}" .
h 6c 'server handlers re-wired by config'
rg -n --hidden 'AddHandler|SetHandler|AddType|php_flag\s+engine' -g '.htaccess' -g '*.conf' -g 'web.config' "${X[@]}" .

# 7. Archive extraction (§6) — minus files that resolve and assert each entry.
h 7a 'archive extraction'
rg -n --pcre2 '\b(AdmZip|adm-zip|extractAllTo|extractEntryTo|unzipper|yauzl|extract-zip|decompress|tar-fs|zipfile\.ZipFile|tarfile\.open|extractall|unpack_archive|zip\.OpenReader|zip\.NewReader|tar\.NewReader|ZipInputStream|getNextEntry|ArchiveInputStream|getNextTarEntry|TarReader|Minitar|ZipArchive|extractTo|PharData|ExtractToDirectory|ExtractToFile)\b|Zip::File|\btar\.(x|extract)\s*\(' "${X[@]}" .
h 7b 'files that resolve and assert an entry (7a minus 7b is the work list)'
rg -l --pcre2 '\b(getCanonicalPath|toRealPath|realpath|IsLocal|is_relative_to|commonpath)\b|filter\s*=\s*["\x27](data|tar)["\x27]|startsWith\([^)]*\b(dest|target|out|root)' "${X[@]}" .

# 8. Image / document / media processors (§7) — imported or shelled out, not the English word — and the guards switched off.
#    A binary name counts as a spawn's first argument or a command string with arguments (`'convert -resize …'`), never a
#    bare `'convert'` tab key.
h 8a 'image, document and media processors'
rg -n --pcre2 '\b(imagemagick|ImageMagick|MiniMagick|mini_magick|image_processing|Imagick|Wand|pyvips|ghostscript|Ghostscript|pdf2image|pdftoppm|pdftocairo|libreoffice|soffice|unoconv|ffmpeg|fluent-ffmpeg|ffprobe|wkhtmltopdf|wkhtmltoimage|exiftool|Thumbnailator|ImageIO|PDFBox|pdf-parse|pypdf|PyPDF2|pdfminer)\b|(\bfrom\s+|require\(\s*)["\x27](sharp|gm|jimp)["\x27]|\b(spawn|execFile|exec|execa|spawnSync|execFileSync|execSync|Popen|run|call|check_output|Command)\w*\(\s*\[?\s*["\x27\x60](convert|magick|identify|mogrify|montage|gs|cwebp|ffmpeg|soffice)["\x27\x60\s]|["\x27\x60](convert|magick|identify|mogrify|montage|gs|cwebp|ffmpeg|soffice)\s+[-\w$"\x27{]|Image\.open\(|Intervention\\Image' "${X[@]}" .
h 8b 'processor guards switched off'
rg -n --hidden --pcre2 'policy domain=|-dNOSAFER|protocol_whitelist|MAX_IMAGE_PIXELS\s*=\s*None|limitInputPixels\s*:\s*(false|0)\b' "${X[@]}" .

# 9. Malware scanning (§8) — zero hits on a repo that re-serves uploads to other users IS the finding. A hand-rolled
#    `quarantined → available` state on the file row counts: read the upload record's status enum, not a keyword.
h 9 'malware scanning (no hit, on an app that re-serves uploads, is the finding)'
rg -n -i --pcre2 '\b(clamav|clamd|clamscan|node-clam|clamdjs|pyclamd|virustotal|malware|anti-?virus)\b|["\x27](av|virus|malware)[-_]?scan' "${X[@]}" .

# 10. Presigned URLs, their TTLs and conditions (§9, §15) — read the TTL line only when the first line hits (alone it is
#     every JWT `expiresIn`) — and public object ACLs (§10).
h 10 'presigned URLs'
rg -n --pcre2 '\b(getSignedUrl|createPresignedPost|presignedPostPolicy|presignedPutObject|presignedGetObject|generate_presigned_url|generate_presigned_post|PresignPutObject|PresignGetObject|presignPutObject|presignGetObject|generatePresignedUrl|generateSignedUrl|generate_signed_url|generateSasUrl|generateBlobSASQueryParameters|generate_blob_sas|temporaryUrl|temporaryUploadUrl)\b' "${X[@]}" .
h 10ttl 'presign lifetimes and size conditions'
rg -n --pcre2 '\b(expiresIn|ExpiresIn|expires_in|signatureDuration|WithPresignExpires)\b[^\n]{0,40}\d|content-length-range|x-goog-content-length-range' "${X[@]}" .
h 10acl 'public object ACLs'
rg -n -i --pcre2 'public-read|PublicRead|PUBLIC_READ|predefinedAcl|makePublic\(|allUsers|PublicAccess\w*\.(Blob|Container)|block_public_acls\s*=\s*false|BlockPublicAcls\s*:\s*false' "${X[@]}" .

# 10b. Public AREAS (§10): a policy granting everyone a prefix, a public bucket, and the app's own registry of public
#      prefixes / served roots. Every grep-4 writer that lands in one is a §10 candidate, whatever its ACL.
h 10b 'public areas: policies, buckets, prefixes'
rg -n --hidden --pcre2 '"Principal"\s*:\s*(\{\s*"AWS"\s*:\s*)?"\*"|\ballUsers\b|allAuthenticatedUsers|storage\.buckets|\bgetPublicUrl\(|\bPUBLIC_\w*(PREFIX|BUCKET|AREA|ROOT|DIR)\b|\b\w*(area|prefix|folder|scope)\s*:\s*["\x27]public/|\bpublic(Path|BaseUrl|Url|Read)\s*:' "${X[@]}" .

# 10c. App-signed links (§15): an HMAC over a key + an expiry, and the URLs that carry `expires` + `sig`. Then grep
#      the signer's method name for its callers — every caller is a minter whose ownership predicate §14 reads.
h 10c 'links the app signs itself'
rg -n --pcre2 '\b(createHmac|hmac\.new|hash_hmac|OpenSSL::HMAC|Mac\.getInstance|hmac\.New)\b[^\n]*\b(expir|ttl|until)|[?&](expires|exp|expiry|ttl)=[^\n]*[?&](sig|signature|hmac|token)=|[?&](sig|signature|hmac)=[^\n]*[?&](expires|exp|expiry)=' "${X[@]}" .

# 11. Every read sink, per lane — the read universe (§11, §12, §17). One line per stack in the repo. Node includes
#     Fastify's `reply.send(stream)` and object-store reads behind a wrapper (`stores.exports.open(row.filePath)`).
h 11-node 'read sinks: JS/TS'
rg -n --pcre2 '\b(readFile|readFileSync|createReadStream|openSync)\s*\(|\bfs\.(promises\.)?open\s*\(|\.(sendFile|download)\s*\(|\bStreamableFile\s*\(|\.send\(\s*[\w.]*\bstream\b|\bnew\s+GetObjectCommand\b|\.(open|download|getObject|readStream|stream)\w*\(\s*[\w.]*\.(filePath|file_path|key|path|storageKey|objectKey)\s*[,)]' -t js -t ts "${X[@]}" .
h 11-py 'read sinks: Python'
rg -n --pcre2 '(?<![\w.])open\s*\(|\b(os|io|codecs)\.open\s*\(|\b(send_file|send_from_directory|FileResponse|safe_join)\s*\(|\.(read_text|read_bytes)\s*\(' -t py "${X[@]}" .
h 11-go 'read sinks: Go'
rg -n --pcre2 '\b(os\.(Open|OpenFile|ReadFile)|ioutil\.ReadFile|http\.ServeFile|http\.ServeContent|c\.(File|FileAttachment|Attachment|SendFile))\s*\(' -t go "${X[@]}" .
h 11-jvm 'read sinks: Java, Kotlin'
rg -n --pcre2 '\bFiles\.(readAllBytes|readString|newInputStream|newBufferedReader|copy|lines)\s*\(|\bnew\s+(File|FileInputStream|FileReader|FileSystemResource|UrlResource)\s*\(' -t java -t kotlin "${X[@]}" .
h 11-ruby 'read sinks: Ruby'
rg -n --pcre2 '\b(send_file|File\.(read|open|binread|readlines)|IO\.(read|binread|readlines))\b|\brender\s+file:' -t ruby "${X[@]}" .
h 11-php 'read sinks: PHP'
rg -n --pcre2 '\b(include|include_once|require|require_once)\b\s*\(?\s*\$|\b(file_get_contents|readfile|fopen|file|fpassthru|highlight_file|parse_ini_file)\s*\(\s*\$|Storage::(get|download|readStream|response)\s*\(|response\(\)->(download|file)\s*\(' -t php "${X[@]}" .
h 11-net 'read sinks: .NET'
rg -n --pcre2 '\b(PhysicalFile|File\.(ReadAllBytes|ReadAllText|OpenRead|Open))\s*\(|\bnew\s+FileStream\s*\(' -t cs "${X[@]}" .

# 12. Fast track for §11 — a request-derived value on the same line as a sink or a path build. Decorator frameworks
#     (NestJS, FastAPI) have no `req.query`: taint arrives as `@Query('name') name` or `dto.filePath` (second line).
h 12a 'a request value on the same line as a sink or a path build'
rg -n --pcre2 '\b(sendFile|download|createReadStream|readFile|readFileSync|send_file|send_from_directory|FileResponse|open|ServeFile|ReadFile|readAllBytes|newInputStream|File|file_get_contents|readfile|fopen|include|require|PhysicalFile|ReadAllBytes|join|resolve|Combine|expand_path|get)\b\s*\(?[^\n;]*(\breq\.(params|query|body)|\brequest\.(args|GET|POST|query_params|path_params|form|params|getParameter)|\bparams\[|\$_(GET|POST|REQUEST|COOKIE)|\$request->(input|query|get|route)|\br\.URL\.Query|\bc\.(Param|Query|PostForm)|\bctx\.(params|query|request))' "${X[@]}" .
h 12b 'path-like decorator parameters and DTO fields'
rg -n --pcre2 '@(Query|Param|Body)\(\s*["\x27](path|file|files|filename|fileName|name|key|filePath|file_path|dir|folder|document|attachment)["\x27]|\b(query|dto|body|params)\.(path|filePath|file_path|key|fileName|filename|dir|folder)\b' "${X[@]}" .

# 13. Safe-path primitives present (set difference against 11/12) — and the ..-stripping anti-pattern (itself a §11 finding).
h 13a 'files holding a safe-path primitive'
rg -l --pcre2 '\b(path\.relative|realpath|realpathSync|is_relative_to|commonpath|safe_join|send_from_directory|IsLocal|OpenRoot|OpenInRoot|toRealPath|getCanonicalPath|GetFullPath|expand_path)\b|startsWith\([^)]*\bsep\b|\broot\s*:' "${X[@]}" .
h 13b 'stripping .. (a finding by itself)'
rg -n --pcre2 '\b(replace|replaceAll|str_replace|gsub|sub|Replace|ReplaceAll)\s*\([^\n]*(\.\.[/\\]|\\\.\\\.|["\x27]\.\.["\x27])' "${X[@]}" .

# 14. Static mounts, listing, dotfiles, symlink policy, nginx alias (§12, §13) — and features that materialise a user-controlled tree (§12).
h 14a 'static mounts, listing, dotfiles, links'
rg -n --hidden --pcre2 'express\.static\(|useStaticAssets\(|serve-static|serveStatic\(|serve-index|serveIndex\(|dotfiles\s*:|fastify/static|ServeStaticModule|StaticFiles\(|static_folder|static_url_path|http\.FileServer|http\.Dir\(|static-locations|addResourceLocations|public_file_server|UseStaticFiles|UseDirectoryBrowser|\bautoindex\s+on|disable_symlinks|FollowSymLinks|Options\s[^\n]*Indexes|follow_symlinks?\s*=\s*True' "${X[@]}" .
h 14b 'features that clone a user'\''s tree'
rg -n --pcre2 '\bgit\s+clone\b|["\x27]git["\x27]\s*,\s*\[?\s*["\x27]clone["\x27]|simple-git|nodegit|isomorphic-git|Repo\.clone_from|PlainClone|Git\.cloneRepository|Rugged::Repository\.clone' "${X[@]}" .
h 14c 'nginx alias, Caddy file servers'
rg -n --hidden '\balias\s+[^\s;]+;|\bfile_server\b' -g '*.conf' -g '*nginx*' -g '*Caddyfile*' -g '*caddy*' "${X[@]}" .

# 15. File-shaped routes (path-, query- and body-keyed: `files/:id`, `@Get('files/private')?key=&sig=`,
#     `@Post('exports/signed-url') {filePath}`), storage reads keyed from the request or a wrapper, and DTO fields
#     through which the client hands a file key or URL back to be stored on a row (§14). 15c reads REQUEST schemas only
#     (response read models name the same fields) and any value type: a project helper (`trimmedText(512)`) is a string.
h 15a 'file-shaped routes'
rg -n --pcre2 '["\x27`/](files?|attachments?|documents?|docs|downloads?|uploads?|media|exports?|invoices?|reports?|receipts?|avatars?|proofs?)/[:{<]\w*|@(Get|Post)\(\s*["\x27][^"\x27]*\b(files?|proof\w*|downloads?|signed-url|exports?|attachments?|media|documents?)\b[^"\x27]*["\x27]' "${X[@]}" .
h 15b 'storage reads keyed from the request'
rg -n --pcre2 '\b(getObject|GetObjectCommand|get_object|download_file|download_fileobj|GetObject|getBlobClient|download_blob|Storage::download)\b[^\n]*\b(req|request|params|query|body|key|id)\b|\bbucket\.file\([^)]*\b(req|request|params|query|body)\b|\.(open|download|getObject|stream)\w*\(\s*[\w.]*\.(filePath|file_path|key|path|storageKey)\s*[,)]' "${X[@]}" .
h 15c 'request fields that carry a file key or URL'
rg -n --pcre2 '\b(path|key|filePath|file_path|fileKey|storageKey|objectKey|fileUrl|\w*(Image|File|Receipt|Attachment|Proof|Scan|Document)(Url|Key|Path))\s*[!?]?\s*:\s*(?!(number|boolean|z\.(number|boolean|enum|array|object|literal|coerce\.number)\b|\w+(Int|Number|Bool|Enum|Id|Ids|Uuid)\w*\())[\w.$]' -g '*[dD]to*' -g '*{[Ii]nput,[Rr]equest,[Bb]ody,[Cc]ommand,[Pp]ayload}*' -g '*serializer*' -g '*forms.py' "${X[@]}" -g '!**/*.{tsx,jsx,vue,svelte}' -g '!**/{web,frontend,client}/src/**' .

# 16. Hand-built Content-Disposition (§16) — and file-sink errors echoed to the client (§17).
h 16a 'Content-Disposition built by hand'
rg -n -i --pcre2 'content-disposition[^\n]*filename\s*=[^\n]*(\$\{|["\x27`]\s*\+|%s|\{\w+\}|#\{|\.\s*\$|Sprintf|format\()' "${X[@]}" .
h 16b 'file errors echoed to the client'
rg -l -0 --pcre2 'sendFile|createReadStream|readFile|send_file|FileResponse|os\.Open|ServeFile|readAllBytes|file_get_contents|readfile|PhysicalFile' "${X[@]}" . \
  | xargs -0 -r rg -n --pcre2 '\b(err|error|e|ex|exc)\.(message|getMessage\(\)|Error\(\))|\bstr\(\s*(e|err|exc)\s*\)|ENOENT|FileNotFoundError|NoSuchFileException'
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
