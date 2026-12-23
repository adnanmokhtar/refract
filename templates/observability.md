---
artifact: observability
purpose: The one line each /setup-project run adds to ai/_setup-history.md, and the local telemetry file.
imported-by: commands/setup-project.md (orchestrator — WARM tier).
---

# Observability

## `ai/_setup-history.md`

Each run adds ONE line at the end. Lines are never edited or removed.

```
<UTC ISO8601> | <mode> | v<version> | <result> | <tracks-applied> | <files-touched> | <duration-ms> | <one-line note>
2026-04-28T13:42:11Z | enhance | v2.0.0 | ok | backend,frontend,security | 47 | 12318 | added security pack; 1 ADR
```

- mode: `create`, `enhance`, `refresh`, `refine`, `upgrade`. result: `ok`, `halt-<rule-id>`, `plateau`, `dry-run`, `error`.
- tracks: commas, no spaces. The note is one short line with no bare `|`.
- A duration or a count you did not measure is written `-`.

## `.claude/_telemetry.jsonl`

One JSON line per event, on this machine only, never committed, off with `--no-telemetry`:

```jsonl
{"ts":"2026-04-28T13:42:01Z","phase":"4","event":"file-written","data":{"path":"ai/conventions.md","bytes":4218}}
```

Nothing reads it back yet. Over 5 MB, move it to `.claude/_telemetry-archive/<YYYY-MM>.jsonl.gz`.

## Never in either

File contents, personal data, absolute home paths, secrets, environment values.
