---
name: diagram-sync
description: "Use to check or redraw an architecture diagram against the real modules: boxes that no longer exist (DF-3), missing nodes, mixed levels."
kind: skill
pack: documentation
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# diagram-sync

A diagram must be drawn from the real modules and checked against them. The picture is always the wrong side: never change code to match it.

## 1. Check what exists (needs nothing but the files)

For each box in a committed diagram (mermaid, C4, PlantUML, Graphviz), find the module, service or folder it names. With a shell, for boxes that carry a path:

```bash
rg -n --pcre2 -o '\["?(?:[\w@-]+/)+[\w.@-]*"?\]' -g '*.{md,mdx}' -g '!**/node_modules/**' -g '!ai/audits/**' . | sed -E 's/^([^:]+:[0-9]+):\["?([^]"]+)"?\]$/\1 \2/' | while read -r at p; do [ -e "${p%/}" ] || echo "DF-3 candidate $at box $p : $(git log -1 --format='%h %s' --diff-filter=RD -- "${p%/}" 2>/dev/null || echo 'no history')"; done; echo "rg exit ${PIPESTATUS[0]} (2 = blocked, never 0 boxes)"
```

- **Stale box (DF-3):** nothing by that name exists. Cite the box's line and the deletion or rename commit. Medium in the README or the main architecture doc, low elsewhere. A path may be relative to a package root. A rename is one finding, not a stale box plus a missing one.
- Fine: an outside system (it has no path; label it external), and one box standing for many modules in a context diagram.

## 2. Check against the module graph

Read `ai/optimize/_dep-graph.json` and `_responsibility-map.md`, made by code-quality's `architectural-diagnosis`. Never build a second graph here. If it is older than HEAD, ask for a new one: a stale graph gives a wrong picture. Without it, do § 1 and report the rest as `UNVERIFIED (no _dep-graph.json)`.

- **Missing node or edge** at the diagram's own level (low).
- **Mixed level:** a context diagram that shows inner modules, or the reverse (low). Stop and let the author choose the split.

## 3. Redraw (only when asked, never in an audit)

Needs a current graph. One diagram is one C4 level: context (systems and people), container (what is deployed), component (modules inside one container). Use the format the repo already uses; a plain repo gets mermaid. Every box carries its path and every arrow the `path:line` that makes it. Put it between marker comments so the next run replaces it, and show the change before writing. Never add a box the graph does not support. A cycle or a dependency that looks wrong is an architecture question: hand it over.

Under `/doc-refresh --audit` this skill writes nothing: it prints the drift.

## Output

```
docs/architecture.md:40  medium  DF-3  box `<name>`: nothing by that name (deleted in <sha>). Fix: remove it and its arrows
DF-3 checked (<k> diagrams, <n> boxes, <m> stale) | graph half checked @ <sha> | UNVERIFIED (no _dep-graph.json) | N/A (no diagram)
```
