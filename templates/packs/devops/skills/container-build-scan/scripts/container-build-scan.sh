#!/usr/bin/env bash
# container-build-scan.sh [root] : every Dockerfile's shipped stage: user, PID 1, layers, lockfile, healthcheck, libc, build checks
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# A tool or lane that did not run prints NOT-RUN or blocked with the reason: that is never a clean result.
# Reads only; working files go to $SCAN (or a new folder under $TMPDIR). bash 3.2 and later.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

X=(-g '!**/{node_modules,vendor,dist,build,out,target,.venv,venv,coverage,.next,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/{docs,ai,.claude,.git}/**')
DF=(--hidden --iglob 'Dockerfile*' --iglob '*.dockerfile' --iglob 'Containerfile*' --iglob '*.containerfile' --iglob '!*.dockerignore'
    --iglob '!**/{node_modules,vendor,dist,build,out,target,.venv,venv,coverage,.next,.turbo,generated}/**'
    --iglob '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' --iglob '!**/{docs,ai,.claude,.git}/**')   # X as --iglob: every --iglob is matched after every -g, so the exclusions must be --iglob too
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*#')   # drops comment-only hit lines
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/container-build.XXXXXX")}"; echo "SCAN=$SCAN"
echo '# 0a inventory: Dockerfiles; ignore files; build invocations (context, file, target) in CI, compose, bake, scripts'
rg --files "${DF[@]}" . | sort > "$SCAN/df.txt"; cat "$SCAN/df.txt"
rg --files --hidden -g '.dockerignore' -g '*.dockerignore' -g '.containerignore' "${X[@]}" . | sort
rg -n --hidden --pcre2 -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '*compose*.{yml,yaml}' -g '**/docker-bake.{hcl,json}' -g '**/Makefile' -g '*.sh' "${X[@]}" \
  '^\s*-?\s*(context|dockerfile|file|target)\s*[:=]|\bdocker\s+(buildx\s+)?build\b[^\n]*\s(-f|--file|--target)\b|\bbake\b' . | "${NC[@]}"
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > chain.awk <<'AWK'
# §1 the shipped stage's effective USER through FROM <stage> (the same chain security iac-scan §1 grep 2a resolves); -v T=<stage> for --target
function lc(s) { return tolower(s) }
toupper($1) == "ARG" && !n { next }
toupper($1) == "FROM" { n++; ref = ""; nm = ""
  for (i = 2; i <= NF; i++) { if ($i ~ /^--/) continue; if (ref == "") { ref = $i; continue } if (toupper($i) == "AS" && i < NF) nm = lc($(i + 1)) }
  par[n] = ref; line[n] = FNR; if (nm != "") idx[nm] = n; next }
toupper($1) == "ARG" && n { for (i = 2; i <= NF; i++) { split($i, a, "="); dec[n, a[1]] = 1; dv[n, a[1]] = a[2] } }; toupper($1) == "USER" && n { usr[n] = $2; set[n] = 1; ul[n] = FNR }
END { if (!n) exit; f = (T != "" && (lc(T) in idx)) ? idx[lc(T)] : n; s = f; h = 0
  while (!set[s] && (lc(par[s]) in idx) && h++ < 50) s = idx[lc(par[s])]
  at = FILENAME ":" (set[s] ? ul[s] : line[f]) ": shipped stage (FROM line " line[f] (T != "" ? ", target " T : "") ")"
  if (!set[s]) { print at " sets no USER; base " par[s] " -> INHERIT-EXTERNAL (read: crane config " par[s] " | jq -r .config.User)"; exit }
  u = usr[s]; v = (u ~ /^(root|0)(:|$)/) ? "ROOT" : "non-root"
  if (u ~ /\$/) { k = u; gsub(/[${}]/, "", k); sub(/:.*/, "", k)
    if ((s, k) in dec) v = "ARG-DRIVEN default=" (dv[s, k] == "" ? "<none>" : dv[s, k]) ((dv[s, k] == "" || dv[s, k] ~ /^(root|0)(:|$)/) ? " -> ROOT unless every caller passes --build-arg" : " -> read the callers' --build-arg")
    else v = "ARG-DRIVEN " k " is not declared in this stage -> expands empty -> ROOT" }
  else if (v != "ROOT" && u !~ /^[0-9]+(:[0-9]+)?$/) v = "non-root NAMED (CT-D14: runAsNonRoot cannot verify it)"
  print at " user=" u " -> " v (s != f ? " [inherited from the stage at line " line[s] "]" : "") }
AWK
) || echo "NOT-RUN: could not write chain.awk into $SCAN: its rows below are missing, not clean"
( cd "$SCAN" && cat > facts.awk <<'AWK'
# §2-§8 facts: logical lines (continuations joined, heredoc bodies held), per-stage state, the shipped stage resolved through FROM <stage>
function lc(s) { return tolower(s) }; function out(c, l, m) { printf "%s:%d: %s %s\n", FILENAME, l, c, m }
function fam(r) { r = lc(r); if (r == "scratch") return "scratch"; if (r ~ /distroless\/static|static-debian|chainguard\/static/) return "static"
  if (r ~ /distroless|chainguard|cgr\.dev|wolfi/) return "distroless"; if (r ~ /alpine/) return "alpine"; if (r ~ /slim|minimal|micro/) return "slim"; return "full" }
function libc(f) { return f == "alpine" ? "musl" : (f == "scratch" || f == "static") ? "none" : "glibc" }
function unq(s,   o, q) { o = ""; while (match(s, /'[^']*'|"[^"]*"/)) { q = substr(s, RSTART, RLENGTH); o = o substr(s, 1, RSTART - 1) ((q ~ /[ \t]\|[ \t]/) ? q : "''"); s = substr(s, RSTART + RLENGTH) } return o s }   # a quoted span is data (`sed 's|a|b|'`) unless it holds a spaced pipe (`sh -c 'x | y'`)
function pin(r, l,   v) { if (lc(r) == "scratch") return; if (r ~ /\$/) v = "ARG-DRIVEN"; else if (r ~ /@sha256:/) v = "digest"; else if (r ~ /:latest$/) v = "LATEST"
  else if (r !~ /:[^\/]*$/) v = "UNTAGGED"; else if (r ~ /:[^:\/]*[0-9]+\.[0-9]+/) v = "version"; else v = "floating"; out("BASE", l, r " pin=" v) }
BEGIN { g["TARGETOS"] = g["TARGETARCH"] = g["TARGETPLATFORM"] = g["BUILDPLATFORM"] = 1 }
hd { if ($0 ~ ("^[ \t]*" hw "[ \t]*$")) { hd = 0; if (hk == "RUN" && hc > 1 && !he) out("HEREDOC-NO-E", hl, hc " commands, no set -e: only the last exit counts") }
     else if ($0 ~ /^#!/) { if ($0 ~ /[ \t]-[a-z]*e/) he = 1 } else if ($0 !~ /^[ \t]*(#.*)?$/) { hc++; if (hc == 1 && $0 ~ /set[ \t]+-[a-z]*e|errexit/) he = 1 }
     next }
{ if (cont) { if ($0 ~ /^[ \t]*#/) next; buf = buf " " $0 } else { if ($0 ~ /^[ \t]*(#|$)/) next; buf = $0; L = FNR }
  if (buf ~ /\\[ \t]*$/) { sub(/\\[ \t]*$/, "", buf); cont = 1; next }
  cont = 0; $0 = buf; I = toupper($1); r = $0; sub(/^[ \t]*[A-Za-z]+[ \t]+/, "", r); while (r ~ /^--[^ \t]+[ \t]+/) sub(/^--[^ \t]+[ \t]+/, "", r) }
(I == "RUN" || I == "COPY" || I == "ADD") && match($0, /<<-?[ \t]*["']?[A-Za-z_][A-Za-z0-9_]*/) { hw = substr($0, RSTART, RLENGTH); sub(/^<<-?[ \t]*["']?/, "", hw)
  hd = 1; hk = I; hl = L; hc = 0; he = ($0 ~ /set[ \t]+-[a-z]*e/) }
I == "FROM" { n++; ref = ""; nm = ""; pf = ""
  for (i = 2; i <= NF; i++) { if ($i ~ /^--platform=/) { pf = substr($i, 12); continue } if ($i ~ /^--/) continue; if (ref == "") { ref = $i; continue } if (toupper($i) == "AS" && i < NF) nm = lc($(i + 1)) }
  fl[n] = L; sn[n] = (nm != "" ? nm : "#" n); if (nm != "") idx[nm] = n
  if (lc(ref) in idx) { pst[n] = idx[lc(ref)]; base[n] = base[pst[n]]; fm[n] = fm[pst[n]] } else { pst[n] = 0; base[n] = ref; fm[n] = fam(ref); pin(ref, L) }
  if (pf != "" && pf !~ /\$/) out("PLATFORM-CONST", L, "--platform=" pf); if (pf ~ /BUILDPLATFORM/) bp[n] = 1
  next }
!n { if (I == "ARG") { split($2, a, "="); g[a[1]] = 1 } next }; I == "ARG" { for (i = 2; i <= NF; i++) { split($i, a, "="); dec[n, a[1]] = 1 } next }
{ for (k in g) if (!((n, k) in dec) && $0 ~ ("[$][{]?" k "([^A-Za-z0-9_]|$)")) { ok = 0; st = n; h = 0; while (st && h++ < 50) { if ((st, k) in envd) ok = 1; st = pst[st] }
    if (!ok) out("ARG-SCOPE", L, k " is a global ARG not redeclared in this stage: it expands empty") } }
I == "ENV" { for (i = 2; i <= NF; i++) if ($i ~ /=/) { split($i, a, "="); envd[n, a[1]] = 1; if (a[1] == "PORT") port[n] = a[2]; if (a[1] == "CGO_ENABLED" && a[2] == "0") cg0[n] = 1 } else if (i == 2) envd[n, $2] = 1 }
I == "WORKDIR" { wd[n] = $2; if ($2 !~ /^[\/$]/) out("WORKDIR-RELATIVE", L, $2) }
I == "SHELL" && /pipefail/ { pfs[n] = 1 }; I == "EXPOSE" { ex[n] = ex[n] " " $2 }; I == "STOPSIGNAL" { sig[n] = $2 }
I == "CMD" || I == "ENTRYPOINT" || I == "HEALTHCHECK" { if (++cnt[n, I] == 2) out("DUP-" I, L, "only the last " I " of a stage counts") }
I == "CMD" { cmd[n] = r; cl[n] = L }; I == "ENTRYPOINT" { ep[n] = r; el[n] = L }; I == "HEALTHCHECK" { hcx[n] = r; hcl[n] = L }
I == "COPY" || I == "ADD" { fr = ""; src = ""; for (i = 2; i < NF; i++) { if ($i ~ /^--from=/) fr = lc(substr($i, 8)); else if ($i !~ /^--/) src = src " " $i }
  if (fr == "" && src ~ / \.\/?( |$)/ && !cp[n]) cp[n] = L; if (fr != "") { cf[n] = cf[n] " " fr; cfs[n, fr] = cfs[n, fr] src; cfl[n, fr] = L } }
I == "RUN" { s = r; if (s ~ /^cd[ \t]/) out("RUN-CD", L, "cd in RUN (use WORKDIR)")
  t = unq(s); gsub(/\|[ \t]*grep[ \t]+-[A-Za-z]*q[A-Za-z]*/, "", t)
  if (t !~ /^\[/ && t ~ /[^|]\|[^|]/ && t !~ /pipefail/) { st = n; h = 0; ok = 0; while (st && h++ < 50) { if (pfs[st]) ok = 1; st = pst[st] } if (!ok) out("PIPE-NO-PIPEFAIL", L, "a failing producer is masked by /bin/sh -c") }
  ins = (s ~ /(^|[ \t;&|(])(npm[ \t]+(ci|install|i)|pnpm[ \t]+(install|i)|yarn[ \t]+install|pip[0-9.]*[ \t]+install|uv[ \t]+sync|poetry[ \t]+install|bundle[ \t]+install|composer[ \t]+install|go[ \t]+mod[ \t]+download|cargo[ \t]+(build|fetch))([ \t;&|]|$)/ || s ~ /(^|[ \t;&])yarn[ \t]*($|&&|;)/) && s !~ /[ \t](-g|--global|--offline)([ \t]|$)/
  if (ins) { dep[n] = 1; if (s ~ /npm|pnpm|yarn/) js[n] = 1; if (cp[n] && !lo[n]) { lo[n] = 1; out("LAYER-ORDER", L, "dependency install after COPY . . at line " cp[n]) } }
  if (s ~ /--omit[= ]dev|--prod(uction)?([ \t=]|$)|npm[ \t]+prune|pnpm[ \t]+deploy|--only[= ]prod/) prn[n] = 1
  if (s ~ /(npm|pnpm|yarn)[ \t]+(run[ \t]+)?build|(^|[ \t])(tsc|nest[ \t]+build|vite[ \t]+build)([ \t]|$)|mvn[ \t].*package|gradle[ \t].*(build|assemble)/) bld[n] = 1
  if (s ~ /go[ \t]+build/) { gob[n] = L; if (s ~ /CGO_ENABLED=0/) cg0[n] = 1; if (s ~ /GOARCH/) gar[n] = 1 }
  if (s ~ /(apt-get|apt|apk|dnf|yum|microdnf)[ \t].*(install|add)[ \t].*(build-essential|gcc|g\+\+|[ \t]make|[ \t]git|-dev([ \t]|$)|alpine-sdk|cmake)/) tl[n] = L
  if (s ~ /(apt-get|apt|apk|dnf|yum)[ \t].*(install|add)[^&;|]*curl/) cu[n] = 1; if (s ~ /(apt-get|apt|apk|dnf|yum)[ \t].*(install|add)[^&;|]*wget/) wg[n] = 1
  if (s ~ /ch(own|mod)[ \t]+-[A-Za-z]*R/) chr[n] = L
  if (s ~ /apt(-get)?[ \t]+([^ \t]+[ \t]+)*update([ \t;&]|$)/ && s !~ /apt(-get)?[ \t]+([^ \t]+[ \t]+)*(install|upgrade|dist-upgrade)([ \t]|$)/) out("APT-UPDATE-ALONE", L, "apt-get update with no install in the same RUN: a later install reuses this layer's stale index (no --check or hadolint rule fires on it, §9)") }
END { if (!n) exit; S = (T != "" && (lc(T) in idx)) ? idx[lc(T)] : n; b = base[S]; f = fm[S]; st = S; h = 0
  while (st && h++ < 50) { if (e == "" && ep[st] != "") { e = ep[st]; eL = el[st] } if (!cst && c == "" && cmd[st] != "") { c = cmd[st]; cL = cl[st] } if (e != "" && c == "") cst = 1
    if (hv == "" && hcx[st] != "") { hv = hcx[st]; hL = hcl[st] } if (sg == "" && sig[st] != "") sg = sig[st]; if (pt == "" && port[st] != "") pt = port[st]; exs = exs ex[st]
    if (cu[st]) cuS = 1; if (wg[st]) wgS = 1; if (tl[st] && !tL) tL = tl[st]; if (chr[st] && !chL) chL = chr[st]; chain[st] = 1; st = pst[st] }
  out("SHIPPED", fl[S], "stage " sn[S] " base=" b " family=" f (T != "" ? " (target " T ")" : ""))
  x = (e != "") ? e : c; xl = (e != "") ? eL : cL
  if (x == "") out("PID1-INHERITED", fl[S], "no CMD/ENTRYPOINT in the chain: read crane config " b " | jq .config.Entrypoint,.config.Cmd")
  else if (x !~ /^\[/) out("PID1-SHELL-FORM", xl, "/bin/sh -c " x " on " f (f == "alpine" ? " (ash tail-execs one command: precedents § 35)" : " (sh stays PID 1)"))
  else { x1 = x; sub(/^\[[ \t]*"/, "", x1); sub(/".*/, "", x1)
    if (x1 ~ /(^|\/)(tini|dumb-init|catatonit|s6-svscan|init)$/) out("PID1-INIT", xl, x1 " reaps and forwards; the app still needs a handler")
    else if (x1 ~ /(^|\/)(npm|npx|yarn|pnpm|bun)$/) out("PID1-PKG-MANAGER", xl, x1 " is PID 1")
    else if (x1 ~ /(^|\/)(ba|da)?sh$/ && x ~ /"-c"/) out("PID1-SH-C", xl, (x ~ /exec[ \t]/ ? "exec present: read it" : "no exec: sh stays PID 1"))
    else if (x1 ~ /\.sh$/) out("PID1-SCRIPT", xl, x1)
    else if (x1 ~ /(^|\/)(su|sudo)$/) out("PID1-SU", xl, x1 " forks the app")
    else out("PID1-EXEC", xl, x1 " is PID 1 with no init: its handler is deploy-safety-scan §5") }
  if (sg != "") out("STOPSIGNAL", xl ? xl : fl[S], sg)
  if (hv == "") out("HC-NONE", fl[S], "(precedents § 29: a nit on Kubernetes-only images)")
  else if (hv !~ /^NONE/) { y = hv; sub(/^.*CMD[ \t]+/, "", y); hb = y; sub(/^\[[ \t]*"/, "", hb); sub(/[" \t].*/, "", hb); sub(/.*\//, "", hb)
    if ((hb == "curl" && !cuS && f != "full") || (hb == "wget" && !wgS && f != "full" && f != "alpine")) out("HC-BINARY", hL, hb " is not in a " f " base and the chain never installs it")
    if (match(hv, /(localhost|127\.0\.0\.1|0\.0\.0\.0):[0-9]+/)) { hp = substr(hv, RSTART, RLENGTH); sub(/.*:/, "", hp)
      if ((exs != "" && index(exs " ", " " hp " ") == 0 && index(exs, " " hp "/") == 0) || (pt != "" && pt != hp)) out("HC-PORT", hL, "probes " hp "; EXPOSE" exs (pt != "" ? " PORT=" pt : "")) } }
  for (st = 1; st <= n; st++) { if (gob[st] && !cg0[st] && libc(f) != libc(fm[st])) out("GO-CGO", gob[st], "CGO default on " fm[st] " (" libc(fm[st]) ") -> " f " (" libc(f) ")")
    if (bp[st] && gob[st] && !gar[st]) out("GO-NO-TARGETARCH", gob[st], "$BUILDPLATFORM builder without GOOS/GOARCH")
    if (bp[st] && dep[st] && !gob[st]) out("BUILDPLATFORM-NATIVE", fl[st], "dependency install on the build platform: native artefacts")
    if (!chain[st]) continue; m = split(cf[st], fs, " ")
    for (j = 1; j <= m; j++) { X = fs[j]; if (!(X in idx) || seen[st, X]++) continue; xi = idx[X]
      rt = (cfs[st, X] ~ /(node_modules|site-packages|venv|\/usr\/local\/lib|vendor|\.so)(\/| |$)/ || index(cfs[st, X] " ", " " wd[xi] " ") || index(cfs[st, X] " ", " / "))
      if (rt && dep[xi] && !gob[xi] && libc(fm[xi]) != libc(fm[st]) && libc(fm[st]) != "none") out("LIBC-MISMATCH", cfl[st, X], "stage " X " (" fm[xi] ", " libc(fm[xi]) ") installs deps -> " fm[st] " (" libc(fm[st]) ")")
      if (cfs[st, X] ~ /node_modules\/?( |$)/ && js[xi] && !prn[xi]) out("RESIDUE", cfl[st, X], "node_modules from stage " X ", which never prunes dev dependencies") } }
  if (js[S] && bld[S] && !prn[S]) out("DEV-DEPS-SHIP", fl[S], "the shipped stage installs and builds with no prune")
  if (tL) out("BUILD-TOOLS", tL, "compilers or git in the shipped chain"); if (chL) out("CHOWN-R", chL, "recursive chown/chmod duplicates every byte into a new layer (COPY --chown)") }
AWK
) || echo "NOT-RUN: could not write facts.awk into $SCAN: its rows below are missing, not clean"
echo '# 1a stage chain (shipped stage = last FROM; re-run with -v T=<stage> for each target 0a printed)'
while IFS= read -r f; do awk -f "$SCAN/chain.awk" "$f"; done < "$SCAN/df.txt"
echo '# 1b CT-D14: workloads with runAsNonRoot: true and no runAsUser (join their images with the NAMED rows above)'
NR_AWK='function f() { if (nr && !ru) printf "%s:%d: NONROOT-NO-UID %s%s\n", FILENAME, dl, kd, im; nr = ru = 0; im = ""; kd = "" }
  FNR == 1 || /^---/ { f(); dl = FNR } /^kind:/ { kd = $2 } /runAsNonRoot:[ \t]*true/ { nr = 1 } /runAsUser:[ \t]*[0-9]/ { ru = 1 }
  /^[ \t]*-?[ \t]*image:/ { x = $0; sub(/.*image:[ \t]*/, "", x); im = im " " x } END { f() }'
{ rg -l --pcre2 -g '*.{yml,yaml}' "${X[@]}" '^\s*runAsNonRoot:\s*true' .; find "$SCAN" -maxdepth 1 -name 'render-*.yaml'; } | while IFS= read -r m; do awk "$NR_AWK" "$m"; done
echo '# 2-8 facts per file (shipped stage first; build-time rows from every stage)'
while IFS= read -r f; do awk -f "$SCAN/facts.awk" "$f"; done < "$SCAN/df.txt" > "$SCAN/facts.txt"; rg -v ': (HC-NONE|PID1-EXEC) ' "$SCAN/facts.txt"
echo "HC-NONE in $(grep -c ': HC-NONE ' "$SCAN/facts.txt") files: a finding only where these gate on health (precedents § 29):"
rg -n --hidden --pcre2 -g '*compose*.{yml,yaml}' -g '*task-def*.json' -g '*taskdef*.json' "${X[@]}" 'condition:\s*service_healthy|"healthCheck"\s*:|^\s*deploy:\s*$' . | "${NC[@]}"
echo "PID1-EXEC in $(grep -c ': PID1-EXEC ' "$SCAN/facts.txt") files: the app is PID 1 with no init; its handler is deploy-safety-scan §5 (rows in $SCAN/facts.txt)"
echo '# 2b entrypoint scripts: every exit path must exec the app'
rg -N 'PID1-SCRIPT' "$SCAN/facts.txt" | while IFS= read -r row; do f=${row%%:*}; s=${row##* }; p=$(rg --files "$(dirname "$f")" -g "${s##*/}" | head -1)
  if [ -z "$p" ]; then echo "$f: entrypoint $s not under $(dirname "$f"): read the context"; elif rg -q '^\s*exec\s' "$p"; then echo "$p: exec present (read every exit path)"; else echo "$p: NO-EXEC"; fi; done
echo '# 3b ignore file per Dockerfile: <file>.dockerignore beside it wins, else the CONTEXT ROOT one (a .dockerignore beside a root-context Dockerfile is ignored)'
IGN() { m=""; rg -q --pcre2 '^\s*(\*\*/)?/?\.git(/|/\*\*)?\s*$' "$1" || m="$m .git"; rg -q --pcre2 '^\s*(\*\*/)?/?\.env(\*|\.\*)?\s*$' "$1" || m="$m .env"
  [ "$2" = js ] && { rg -q --pcre2 '^\s*(\*\*/)?/?node_modules(/|/\*\*)?\s*$' "$1" || m="$m node_modules"; }; echo "${m:- none}"; }
while IFS= read -r f; do d=$(dirname "$f"); j=""; rg -q -i --pcre2 '^\s*(COPY|ADD)\s+(?![^\n]*--from=)' "$f" || { echo "$f: copies nothing from its context"; continue; }; rg -q '\b(npm|pnpm|yarn)\b' "$f" && j=js
  if [ -f "$f.dockerignore" ]; then echo "$f: per-file ignore lacks:$(IGN "$f.dockerignore" $j)"; continue; fi
  a="ctx=$d: $([ -f "$d/.dockerignore" ] && echo "lacks:$(IGN "$d/.dockerignore" $j)" || echo NONE)"; [ "$d" = . ] || a="$a | ctx=.: $([ -f .dockerignore ] && echo "lacks:$(IGN .dockerignore $j)" || echo NONE)"; echo "$f: $a"; done < "$SCAN/df.txt"
echo '# 4 lockfile not enforced inside the build (CI auto-freeze does not reach RUN; ENV CI=true did not freeze pnpm 9.15.9 either)'
rg -n --pcre2 "${DF[@]}" '\b(npm\s+(i|install)\b(?!\s+(-g|--global)\b)|pnpm\s+(i|install)\b(?![^\n]*--frozen-lockfile)|yarn(\s+install)?\s*(&&|;|\\|$)(?![^\n]*--(frozen-lockfile|immutable))|pip3?\s+install\b(?=[^\n]*\s(-r|--requirement)\b|[^\n]*\s\.(\s|$))(?![^\n]*(--require-hashes|\s-c\s|--constraint))|uv\s+sync\b(?![^\n]*--(locked|frozen))|cargo\s+(build|install)\b(?![^\n]*--locked)|bundle\s+install\b(?![^\n]*--(frozen|deployment))|go\s+build\b[^\n]*-mod=mod)' . | "${NC[@]}"
echo '# R routed to security iac-scan §1 when installed (secret ARG/ENV, TLS verification off, curl|sh, ADD URL): listed, never posted here'
rg -n -i --pcre2 "${DF[@]}" '^\s*(ARG|ENV)\s+\w*(SECRET|TOKEN|PASSW(OR)?D|API_?KEY|PRIVATE_?KEY|ACCESS_?KEY|CREDENTIAL)\w*|curl\b[^\n]*\s(-k|--insecure)\b|--no-check-certificate|NODE_TLS_REJECT_UNAUTHORIZED\s*=?\s*["\x27]?0|strict-ssl\s+false|--trusted-host|--allow-untrusted|GIT_SSL_NO_VERIFY|\b(curl|wget)\b[^|\n]*\|\s*(sudo\s+)?(ba|z|da)?sh\b|^\s*ADD\s+(--\S+\s+)*https?://' . | "${NC[@]}"
echo '# 7 bump bot for base images (precedents § 31) and runtime versions to read against the release schedule'
rg -n --hidden --pcre2 -g '.github/dependabot.y*ml' -g '{renovate,.renovaterc}*' -g '.github/renovate*' '^\s*-?\s*package-ecosystem:\s*["\x27]?docker|^\s*directory:|"(docker|dockerfile)"|\bextends\b' . | "${NC[@]}"
echo '# 9 build-check lane (T): docker build --check + hadolint per file; a parse error or an unresolved base is NOT-RUN for that file'
HL="hadolint/hadolint:v2.15.1@sha256:32dac94127fd60b7b7e3fbfc65e1383b9b5e25c9bfd7b8536de7a539fe68a12d"
if docker info >/dev/null 2>&1; then while IFS= read -r f; do docker build --check -f "$f" "$(dirname "$f")" > "$SCAN/check.out" 2>&1; rc=$?
    if rg -q 'Check complete' "$SCAN/check.out"; then echo "$f: check rc=$rc $(rg -o 'WARNING: \w+' -r '$0' "$SCAN/check.out" | sed 's/WARNING: //' | sort | uniq -c | awk '{printf "%s%s ", $2, ($1 > 1 ? "x" $1 : "")}')"
    else echo "$f: check NOT-RUN $(rg -m1 -o 'ERROR: .{0,100}' "$SCAN/check.out")"; fi
    docker image inspect "$HL" >/dev/null 2>&1 || { echo "$f: hadolint NOT-RUN (image not local — to enable: docker pull $HL)"; continue; }
    docker run --pull=never --rm -i "$HL" hadolint -f json --failure-threshold warning - < "$f" > "$SCAN/hl.json"; rc=$?
    if rg -q '"DL1000"' "$SCAN/hl.json"; then echo "$f: hadolint NOT-RUN (parse error at line $(rg -o '"line":(\d+)' -r '$1' "$SCAN/hl.json" | head -1))"
    else echo "$f: hadolint rc=$rc $(rg -o '"code":"(DL\d+|SC\d+)","column":\d+,"file":"[^"]*","level":"(error|warning)"' -r '$1' "$SCAN/hl.json" | sort -u | tr '\n' ' ')"; fi
  done < "$SCAN/df.txt"; else echo '9: blocked (no docker daemon): docker build --check -f <file> <ctx>; docker run --rm -i <HL> hadolint -f json --failure-threshold warning - < <file>'; fi
echo '# 10 reproducibility claims (only a claim makes §10 a finding) and the recorded size baseline'
rg -n -i --pcre2 --hidden -g '*.{md,yml,yaml,hcl,json}' --iglob 'Dockerfile*' --iglob '!**/{node_modules,vendor,fixtures,testdata,.claude,.opencode,.cursor,.git,ai}/**' '\breproducible[- ](builds?|images?|containers?)\b|\bSLSA\b[^\n]*\b(L|level\s*)3\b|SOURCE_DATE_EPOCH|rewrite-timestamp' . | "${NC[@]}"
rg -n -i --pcre2 -g '**/runbooks/docker.md' '\b\d+(\.\d+)?\s*(MB|GB|MiB|GiB)\b' .
exit 0   # the last search finding nothing is a normal end, not a failure
