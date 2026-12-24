---
name: env-diff
description: "Use when an app will not start, or works on one machine and not on another, or after a branch added settings: compares .env with .env.example and the settings schema and names missing, extra, overridden and unchecked keys. Never prints a value."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# env-diff

Compares setting names, never values. A value in the output is a leak: read files only through a command that cuts the value off.

## Steps

1. **List the files and the schema.** `find . -maxdepth 3 -name '.env*' -not -path '*/node_modules/*'`; the schema is where joi, zod, pydantic-settings or the framework reads them. Pair `.env` with its example for each app found on disk. No schema found: report `triage: NOT RUN (schema not located)`; do not guess what is required.
2. **Compare the names:**
   ```bash
   keys() { sed -nE 's/^(export +)?([A-Za-z_][A-Za-z0-9_]*)=.*/\2/p' "$1" | sort -u; }
   keys .env.example > "$TMPDIR/ex"; keys .env > "$TMPDIR/live"
   comm -23 "$TMPDIR/ex" "$TMPDIR/live"   # missing
   comm -13 "$TMPDIR/ex" "$TMPDIR/live"   # extra
   ```
   An empty example proves nothing.
3. **Say what each missing key does**, from the schema:

| Class | Schema says | Effect |
|---|---|---|
| BOOT-BLOCKING | required, no default | the app does not start |
| SILENTLY-DEGRADED | optional with a default | it starts, and one feature is off or falls back: name it. The dangerous one |
| INERT | optional, and the code checks | nothing |

4. **Find overrides.** Loaders read several files (`.env`, `.env.local`, `.env.<mode>`), and the shell and compose can win over all. Read this loader's order in its documents. A name in more than one place is `SHADOWED`: list them and say which wins. An override file that is committed is a bug.
5. **Check what reaches the browser.** The bundler puts names with its prefix (`VITE_`, `NEXT_PUBLIC_`…) into public files. A secret-looking name with that prefix: stop and report a leak. A name without it, read in client code, is undefined.
6. **UNVALIDATED**: read in the code, absent from the schema.
7. **Before calling a key dead**, search the whole repository: other apps, CI, Docker files, scripts.
8. `git ls-files '.env*'` shows a real `.env`: a security incident, reported first.

## Output

```
Env diff: <file> vs <example>   schema <path>
BOOT-BLOCKING <n>: <KEY> …
SILENTLY-DEGRADED <n>: <KEY>: <what is off>
INERT <n>: …   SHADOWED <n>: <KEY>: <files> → <winner>
ORPHAN <n>: <KEY> …   UNVALIDATED <n>: <KEY>  <path:line>
Boot risk: <HIGH | none>   Silent risk: <features>
```

Clean means every name was compared and the schema was read.
