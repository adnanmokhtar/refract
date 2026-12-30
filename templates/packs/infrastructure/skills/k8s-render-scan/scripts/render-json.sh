#!/usr/bin/env bash
# render-json.sh <scan-dir>: write render-<env>.json beside every render-<env>.yaml when render.sh could not (no yq).
# Uses ruby, or python3 with PyYAML. Each object carries __src {env, origin, root, file, line}. A raw manifest and a chart
# template keep their own file; for a Kustomize object the file is the rendered one, so find its source by kind and name.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
S="${1:?scan dir}"; ls "$S"/render-*.json >/dev/null 2>&1 && exit 0
if command -v ruby >/dev/null 2>&1; then R=ruby
elif python3 -c 'import yaml' >/dev/null 2>&1; then R=python3
else echo "NOT-RUN: no yq, ruby or PyYAML: the joins have no JSON. Read render-<env>.yaml with the questions in SKILL.md."; exit 3; fi
awk -F'\t' 'NR > 1 { print $1 "\t" $2 "\t" $6 }' "$S/render-ledger.tsv" | while IFS="$(printf '\t')" read -r env origin root; do
  y="$S/render-$env.yaml"; [ -f "$y" ] || continue
  if [ "$R" = ruby ]; then
    ruby -ryaml -rjson -e 'f, e, o, r = ARGV; out = []; doc = []; src = nil; base = 0; at = nil
      flush = lambda { x = (YAML.load(doc.join) rescue nil)
        out << x.merge("__src" => {"env" => e, "origin" => o, "root" => r, "file" => src || f, "line" => at, "values" => nil}) if x.is_a?(Hash) && x["kind"]
        doc = []; at = nil }
      File.readlines(f).each_with_index { |l, i|
        if l =~ /^---\s*$/ then flush.call; next end
        if l =~ /^# render-src: file=(\S+)/ then src = $1; base = i + 1 end
        if l =~ /^# Source: [^\/]+\/(\S+)/ then src = r + "/" + $1; base = nil end
        at ||= (base && i + 1 - base) if l =~ /^[^#\s]/
        doc << l }
      flush.call; puts JSON.generate(out)' "$y" "$env" "$origin" "$root" > "$S/render-$env.json"
  else
    python3 -c 'import sys, yaml, json, re
f, e, o, r = sys.argv[1:]; out = []; doc = []; src = None; base = 0; at = None
def flush():
    global doc, at
    try: x = yaml.safe_load("".join(doc))
    except Exception: x = None
    if isinstance(x, dict) and x.get("kind"): out.append(dict(x, __src=dict(env=e, origin=o, root=r, file=src or f, line=at, values=None)))
    doc = []; at = None
for i, l in enumerate(open(f)):
    if re.match(r"---\s*$", l): flush(); continue
    m = re.match(r"# render-src: file=(\S+)", l)
    if m: src = m.group(1); base = i + 1
    m = re.match(r"# Source: [^/]+/(\S+)", l)
    if m: src = r + "/" + m.group(1); base = None
    if at is None and base is not None and re.match(r"[^#\s]", l): at = i + 1 - base
    doc.append(l)
flush(); print(json.dumps(out, default=str))' "$y" "$env" "$origin" "$root" > "$S/render-$env.json"
  fi
done
echo "render-json: written by $R (yq is absent)"
