---
name: doc-structure-scan
description: "Use to check docs against each other: links, anchors, the docs gate, ADRs, changelog, translations, nav, placeholders."
kind: skill
pack: documentation
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: doc-structure-scan

Finds where a doc set no longer fits together. A finding names the doc line and what it fails to reach: the file, the target page's headings, the other ADR, the source page, or the gate's own config line.

## Run it

`scripts/doc-structure-scan.sh <root>` runs the engine's structure lanes (`doc-claims.py` in `doc-drift-scan`), lists every docs gate with its settings, the links into the docs from code and alerts, the declared languages, and the link and changelog tools that are installed. `NETWORK=1` also checks external links. Rows are candidates; exit 1 means rows, 2 means blocked. How each site writes anchors and menus, and what each tool's exit code means (lychee: 2 is broken links, 1 and 3 are its own failure): `references/renderers-and-tools.md`.

**Without Bash:** open the site config first (it names the renderer, the menu, the languages and the strictness), then follow each link, heading, ADR and menu entry by hand.

A site build with strict on is the strongest proof for classes 1, 2 and 14. Only in a scratch copy, never in the repo.

## Classes

### 1. Relative link to a missing file (DL-1)
Try the renderer's forms: no extension, `index.md`, `README.md`, `.html` for `.md`. A link that differs only in letter case works on a Mac and breaks on Linux. Look for a rename in git. Medium.

### 2. Anchor missing (DL-2)
Turn the target's headings into slugs the way its renderer does: GitHub keeps letters of any language and numbers duplicates `-1`; MkDocs drops non-ASCII unless told otherwise and uses `_1`. Custom ids (`{#id}`, `id=`, `<a name>`) count; `#L42` and `#top` are fine. One renamed heading with twelve links to it is one finding with twelve places. Medium.

### 3. External link dead (DL-3)
Only with `NETWORK=1`. 404, 410 or no DNS, twice. 403, 429 and 999 are not dead. Low; medium in a setup page. Offline: `N/A (offline)`.

### 4. The docs gate cannot fail (DL-4)
Would a planted broken link and a planted broken anchor pass, as configured? Docusaurus `onBrokenAnchors` and `onBrokenMarkdownLinks` default to warn; MkDocs needs `strict` and `validation.links.anchors: warn`; lychee-action `fail: false`; `remark` without `--frail`; `oasdiff breaking` without `--fail-on ERR`; Spectral with no ruleset; `continue-on-error`; a job that runs on the main branch only. Prove by planting both in a scratch copy and seeing exit 0. Each silenced gate is its own finding. No gate at all is advice, not a finding. Medium.

### 5. A link into the docs from code, alerts or config (DK-3)
`runbook_url`, doc paths in strings and error messages, links to this repo's own files. File and heading must both exist. Templated URLs are fine. Medium; high for an alert's runbook.

### 6. Supersession (DX-1)
The other ADR does not exist, or only one of the two says it: readers follow a dead decision. "Amends" or "supersedes the X part of" is partial and fine. Medium.

### 7. Status and index (DX-2)
A status missing or outside the project's own template list; an index that disagrees with a file or leaves one out. Words after the first ("Accepted, amended by …") are fine. Low.

### 8. Numbers (DX-3)
Two files with one number, or a title whose number is not the file's. Low.

### 9. Changelog form (DH-2)
Versions out of order or twice, dates not ISO, compare links to the wrong tag, `[Unreleased]` not first or comparing from an old version. A generated changelog follows its generator's form and is fixed there. Low.

### 10. Translation missing (DI-1)
A language the config declares lacks a page and no written policy allows it. `fallback_to_default: true` hides the gap from readers of the build, not from readers of the page. Low.

### 11. Translation stale (DI-2)
Commits touched the source after the translation's marker and no banner says so. Without a marker, compare commit times: `unconfirmed`. Needs full history. Low; medium on a setup page.

### 12. Translation differs (DI-3)
A command, statement or link target the source page does not have. Translated comments and sample values are fine. Medium: that reader runs the old command.

### 13. Placeholder (DF-1)
`TBD`, `TODO`, `FIXME`, `lorem ipsum`, `<insert …>` in published prose. Fine inside a config sample, a roadmap or a proposed ADR. Low.

### 14. Orphan or empty menu entry (DF-2)
A menu entry with no page, or a page in no menu, not listed in `not_in_nav`, and linked from nowhere. Generated sidebars have no orphans. Low.

## Prove it

Oracles V430 to V432 and V445, V447 to V449; exceptions in [`precedents/documentation.md`](../../../../snippets/precedents/documentation.md). In dated records only the links count. A green docs job proves nothing about class 4. A tool that is not installed is `NOT-RUN`. A high row gets a second look by someone else, or is marked `self-verified`. Markdown style is not a finding unless the project enforces the linter.

## Output

```
docs/setup.md:14  medium  DL-2  <the link, and what the target really has>. Also: <other places>. Fix: <change>
Classes: <each of the 14: found n | looked, none | N/A why | NOT-RUN why>
```
