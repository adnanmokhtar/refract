# How each docs site writes anchors and menus, and how each tool exits

## Renderers

| Renderer | Anchors (2) | Nav (14) | Gate that can fail (4) | Locales (10–12) |
|---|---|---|---|---|
| **GitHub / plain repo** | github-slugger: lowercase, punctuation dropped, Unicode kept, `-1` duplicates; `<a name>`, `id=` | none | a lychee or remark CI step | `docs/<lc>/`, `README.<lc>.md` |
| **MkDocs** 1.6 | `toc` slugify: ASCII unless `pymdownx.slugs`, `_1` duplicates; `attr_list` `{#id}` | `nav`, `not_in_nav` | `strict: true` or `mkdocs build --strict`, and `validation.links.anchors: warn` (default `info`) | mkdocs-static-i18n (`fallback_to_default: true` hides gaps) |
| **Docusaurus** 3.10 | github-slugger, `{#id}` | `sidebars.*` doc ids | `onBrokenLinks: throw` (default), `onBrokenAnchors` and `onBrokenMarkdownLinks` (default `warn`) → `throw` | `i18n.locales`, `i18n/<lc>/docusaurus-plugin-content-docs/current/` |
| **Sphinx** 9.1 | labels; MyST heading anchors → CHECK | toctree | `sphinx-build -W --keep-going`, `-n` when nitpicky is policy | `locale_dirs`, sphinx-intl (`stat` exit is not a gate) |
| **mdBook** 0.5 | mdBook ids (lowercase, `-1`) | `SUMMARY.md` | `[output.linkcheck] warning-policy = "error"` (default `warn`) | none |
| **VitePress / Hugo** | GitHub-like [K?] | sidebar config [K?] | the build's dead-link option [K?] | `locales` / `languages` |

## Tools

Only a binary already installed in the repo, never `npx -y`, in a scratch copy where it writes caches.

| Tool | Command (offline) | Exit map | Trap |
|---|---|---|---|
| lychee 0.24 | `lychee --offline --include-fragments --no-progress --format json './**/*.md'` | 0 ok · **2 broken links** · 1 runtime / config error · 3 config file | reversed against every linter; fragments only on GET; JS anchors invisible |
| markdownlint-cli2 0.23 | `node_modules/.bin/markdownlint-cli2 "**/*.md" "#node_modules"`, only when the repo has a config | 0 · 1 errors · 2 the tool failed | MD051 is same-file only; no MD057 |
| rumdl 0.3 | `rumdl check .` (pinned, pre-1.0) | 0 · 1 violations · 2 tool error | `rumdl fmt` exits 0 with violations left |
| remark-validate-links 13 | `node_modules/.bin/remark --use remark-validate-links --frail --quiet .` | `--frail`: warnings exit 1 | without `--frail` every warning exits 0 |
| python-kacl 0.7 | `kacl-cli verify --json` | **exit = error count** | the PyPI package `kacl` is another project |
| site builds | `mkdocs build --strict` · `sphinx-build -W --keep-going -b dummy` · `docusaurus build`, in a scratch copy with the pinned toolchain | non-zero on failure | builds need the install; never in the audited tree |
