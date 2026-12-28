---
name: api-snapshot
description: "Writes the OpenAPI spec of an API, compares it with the committed one and stops a breaking change that has no decision record: after routes or DTOs change, or does this break clients. The running route is endpoint-test-method."
kind: skill
pack: backend
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# api-snapshot

`api-snapshots/openapi.v1.json` is the published contract: name that path in every handoff. One file for each API version; compare within a version only. Needs a project that can write OpenAPI.

1. **Write the current spec from a fresh build**, never from a cached file: the framework's own export, or the route it serves (`references/<framework>.md`).
2. **No committed spec yet?** Nothing can be compared, so never report a clean result. Commit the first one with the API, and `api-snapshots/README.md` beside it with what a spec cannot say: the envelope, the error `code` values, the shape of a field error (`field` is a path such as `items[0].quantity`), the paging style and its `meta` keys, the streaming routes. Copy each from the pattern that decided it (`ai/patterns/api-contract.md`, `error-handling.md`, `pagination.md`); one that nobody decided is the finding. Report `baseline: established (first delivery, no diff performed)`.
3. **Compare:**
   ```bash
   oasdiff breaking api-snapshots/openapi.v1.json current.json --fail-on ERR   # exit 1: a breaking change
   oasdiff changelog api-snapshots/openapi.v1.json current.json                # to read; never the verdict
   ```
   Without `--fail-on ERR` it prints the breaks and still exits 0: that run counts as NOT-RUN. Pin the Go binary or the image `tufin/oasdiff`; there is no oasdiff on npm. Without the tool, compare the two files by hand and say so.
4. **Judge each change** with its route, field and old shape, by `ai/patterns/api-contract.md` § Evolution rules. Also breaking: sign-in newly required, a success status changed, an accepted enum value removed; a rename is a removal and an addition.
5. **A break with no record in `ai/decisions/` stops the merge.** With one, warn and ask. The new baseline is committed in the same pull request as the record.
6. **With a running local build**, check the app against its own spec: `st run <spec url> --url <base> --checks all --max-examples 50 --seed 1`. Its stateful checks follow only `links` written inside the response object (`responses."201".links`); 0 links covered means they did not run.

**What it cannot see.** Streams (SSE, NDJSON, chunked) have no response model: keep one sample record committed and compare it, or list the route as not compared. A generator upgrade can change the `openapi:` version and hide a break as noise: record that version, change it alone.

**In CI**, on every pull request: build, start, wait for health, fetch the spec, then step 3 with a pinned binary.

## Output

```
API snapshot: <branch>   <n> changes   baseline <path> | established
Breaking: <METHOD path>  <field: old → new>   record: <ADR | none → merge blocked>
Added: …
Not compared: <streaming routes> · <tool NOT-RUN: why>
```

After a break: keep the old form beside the new one for a period and record it, or undo the change. Never delete the baseline or drop the flag to pass.
