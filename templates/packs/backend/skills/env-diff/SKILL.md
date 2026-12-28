---
name: env-diff
description: "Compares .env with .env.example and the settings schema, by name only: missing, extra, overridden and unchecked keys. For an app that will not start, works on one machine only, or a branch that added settings."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# env-diff

Compares setting names, never values. A value in the output is a leak: read files only through a command that cuts the value off.

1. **List the files and the schema.** `find . -maxdepth 3 -name '.env*' -not -path '*/node_modules/*'`; the schema is where joi, zod, pydantic-settings or the framework reads them. Pair `.env` with its example for each app. No schema found: report `triage: NOT RUN (schema not located)`; do not guess what is required.
2. **Compare the names:**
   ```bash
   keys() { sed -nE 's/^(export +)?([A-Za-z_][A-Za-z0-9_]*)=.*/\2/p' "$1" | sort -u; }
   keys .env.example > "$TMPDIR/ex"; keys .env > "$TMPDIR/live"
   comm -23 "$TMPDIR/ex" "$TMPDIR/live"   # missing
   comm -13 "$TMPDIR/ex" "$TMPDIR/live"   # extra
   ```
   An empty example proves nothing.
3. **Say what each missing key does**, from the schema. BOOT-BLOCKING: required, no default. SILENTLY-DEGRADED: optional with a default, so the app starts and one feature is off or falls back: name it; the dangerous one. INERT: optional, and the code checks.
4. **Find overrides.** Loaders read several files (`.env`, `.env.local`, `.env.<mode>`), and the shell and compose can win over all: read this loader's order in its documents. A name in more than one place is `SHADOWED`: list them and say which wins. An override file that is committed is a bug.
5. **What reaches the browser.** The bundler puts names with its prefix (`VITE_`, `NEXT_PUBLIC_`…) into public files. A secret-looking name with that prefix: stop and report a leak. A name without it, read in client code, is undefined.
6. **UNVALIDATED**: read in the code, absent from the schema. Before calling a key dead, search the whole repository: other apps, CI, Docker files, scripts.
7. `git ls-files '.env*'` shows a real `.env`: a security incident, reported first.

## Output

```
Env diff: <file> vs <example>   schema <path>
BOOT-BLOCKING <n>: <KEY> …
SILENTLY-DEGRADED <n>: <KEY>: <what is off>
INERT <n>: …   SHADOWED <n>: <KEY>: <files> → <winner>
ORPHAN <n>: <KEY> …   UNVALIDATED <n>: <KEY>  <path:line>
Boot risk: <HIGH | none>   Silent risk: <features>
```
