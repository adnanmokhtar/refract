---
name: doc-drift-scan
description: "Checks docs and diagrams against the code: paths, commands, flags, env variables, endpoints, versions, runbook resources and release notes that are no longer true. Not for links, ADRs or translations (doc-structure-scan) or samples (doc-sample-scan)."
kind: skill
pack: documentation
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: doc-drift-scan

Finds what a doc tells its reader that the code or the config no longer backs. A row is a finding when you hold both ends: the doc line, and the line that says otherwise, or the search that shows nothing says it.

Axes: **DEAD** (it was deleted or renamed: DR-1 to DR-4, DE-1, DA-1, DK-1, DK-2, DF-3), **WRONG** (it behaves otherwise: DR-5, DS-2, DS-3, DE-3, DA-1 method), **UNDOCUMENTED** (readers need it: DE-2, DH-1).

## Run it

`scripts/doc-drift-scan.sh <root>` runs the engine `scripts/doc-claims.py`, which looks up every claim of every human doc: rows are `id · status · class · surface · doc · line · claim · detail` (MISS, WRONG, or CHECK: read it). `DOCS=<a,b>` limits the docs; leave it empty when code changed, since any doc may now be false. Exit 1 means rows, 2 means blocked. Afterwards `doc-claims.py . --recheck=<id>` proves one row and `--claim=<value>` lists every place with the same cause.

More than a few hundred rows is a scope mistake (dated records, tool config, `ai/`): settle that before reading rows. Where each stack keeps its scripts, flags, env, routes and pins: `references/oracles.md`. **Without Bash:** read each doc and look every claim up by hand there.

## Classes

### 1. Dead path (DR-1)
Try the root, the doc's own folder and every package root, then the file name anywhere. `git log --diff-filter=RD -- <path>` tells a rename from a deletion. Not a finding: an ignored or built file, a file the step before creates.

### 2. Dead symbol (DR-2)
Only names of this project, not of a framework or library.

### 3. Dead script or target (DR-3)
Judge it in the package where the doc runs it: follow `cd`, `--filter`, `-C`. A dependency's binary is fine; a script that lives only in a sub-package and is run from the root is not. High.

### 4. Dead flag (DR-4)
Only the project's own tools. Open the parser and what it imports; watch for `--no-` forms and flags built from a variable.

### 5. Deprecated taught as current (DR-5)
Marked deprecated in the code or the spec, and the doc does not say so. A migration guide names the old one on purpose.

### 6. Version against the pins (DS-2)
No pin admits the version the doc asks for, or the doc admits one every pin excludes: `.nvmrc`, `engines`, `requires-python`, `go.mod`, Dockerfile, compose image tags, the CI matrix. A wider range is fine when CI tests it. No pin: `unconfirmed`.

### 7. Wrong package manager (DS-3)
A contributor's step uses another tool than the lockfile's. Installing the published package with any tool is fine.

### 8. Dead env variable (DE-1)
Nothing reads or sets it: look for prefixes, a config service's key, SDK and platform variables, load-test scripts.

### 9. Required variable undocumented (DE-2)
Go through the schema key by key: required at boot, no default, and in no doc, env example comment or error text. Opens on the schema line. High.

### 10. Default or values wrong (DE-3)
Default, unit or allowed values differ from the schema's. High when it touches security or money. A deploy file that overrides the default may be what the doc describes.

### 11. Endpoint not served (DA-1)
Apply the global prefix and version first. Another product's port in a `curl` is fine. The spec itself against the code belongs to backend `http-contract-scan` § 10 when that pack is installed.

### 12. Breaking change unannounced (DH-1)
A `!:` or `BREAKING CHANGE:` commit, or a removed route or field between two tags, that the release's own section does not mention. High for a published package or API. Fix a generated changelog at its source. No tags: `N/A`, never clean.

### 13. Runbook command (DK-1)
Classes 1, 3 and 4 inside a runbook (its folder, or Rollback and Mitigation headings). Always high.

### 14. Runbook resource (DK-2)
The manifests declare that kind but not that name, namespace, compose service, alert or queue. High; critical when the old name now belongs to something else. Fine: made by a third-party chart, out of band, or earlier in the same runbook. The engine does not see these, read them by hand: a size in a create command against the repo's own inventory or IaC, and a table called dropped that a migration or the schema still creates (medium).

### 15. Diagram box for nothing (DF-3)
Each box of a committed diagram names a module, service or folder that exists; the script checks boxes that carry a path, the rest by hand. A rename is one finding, not a stale box plus a missing one. Fine: an outside system, one box for many modules in a context diagram. Medium in the README or the main architecture doc, low elsewhere. The picture is always the wrong side.
A missing node or arrow (low) needs `ai/optimize/_dep-graph.json` from code-quality's `architectural-diagnosis`, no older than HEAD. Without it: `UNVERIFIED (no _dep-graph.json)`, never a second graph built here. Redrawing is `@doc-writer`'s.

One step lower in internal guides than in a README, setup page, runbook or published reference.

## Prove it

`--recheck=<id>` still prints the row, and no exception in [`precedents/documentation.md`](../../../../snippets/precedents/documentation.md) covers it; oracles V433 to V439, V445, V446. **Do not say which side is wrong**: a doc that is the contract (a spec-first file, a published reference, a public tool's flags) is never edited to match the code. A high row gets a second look by someone else, or is marked `self-verified`. Never write into the repo.

## Output

```
Doc drift — DEAD=<n> WRONG=<n> UNDOCUMENTED=<n> STALE=<n>
docs/setup.md:14  high  DEAD  DR-3  <claim> : <what is true, path:line>. Also: <other places>. Fix: <change>. Recheck <id>
Classes: <each of the 15: found n | looked, none | N/A why | blocked why>
```

The header is a contract `/doc-refresh` reads. STALE counts docs whose `Updated:` stamp is over 30 days old; it is information, not a fault. Agent-facing files (`ai/**` other than runbooks and decisions, `CLAUDE.md`) go to the learning pack.
