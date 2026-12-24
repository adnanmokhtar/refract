# V2 anchors: schema

`ai/migration/_v2-anchors.md` tells the migration commands and `~/.claude/scripts/validate-migration-artifacts.sh` what is particular to this project. `/setup-project` writes it; `/migration-scan` fills what is missing.

## Frontmatter

Scripts read these keys one per line, exactly as spelled.

```yaml
---
project_kind: backend-nest          # frontend-* | backend-* | data-* | mobile-* | mixed | api-other
roots:                              # optional: one kind per V2 folder, for a monorepo
  - { path: apps/api, kind: backend-nest }
  - { path: apps/web, kind: frontend-react }
v1_root: ../legacy                  # absolute, or relative to this repo
v2_root: src/
v1_status: production-stable        # | actively-developed | frozen | reference
v1_reference_commit: <sha>          # the oracle while V1 still changes
v1_api_frozen: true
v1_remote: origin                   # /migration-sync pulls V1 from here
v1_branch: main                     # default: the upstream of v1_root's branch; with neither, /migration-sync halts
v1_sync_state: ai/migration/sync-state.md
parity_test_root: tests/parity/
ledger_path: ai/migration/ledger.md
contracts_dir: ai/migration/contracts
plans_dir: ai/migration/plans
audits_dir: ai/migration/audits
perf_dir: ai/migration/perf-decisions
runbooks_dir: ai/runbooks
default_reviewer: <name>            # approves heavy rows when CODEOWNERS names nobody
keepalive_layout: <path>            # only when the framework caches pages: the layout that does it
keepalive_exclude_var: <name>       # and the variable that lists the pages it leaves out
---
```

**`project_kind`** decides which things are counted. The part before the hyphen matters; the rest is for people, so a new stack needs no change here. A server-only port declares `backend-…`: `api-other` counts screen parts and raises false alarms. `mixed` decides file by file, from `roots:` and then the extension. A missing or unknown value fails the gate.

**`roots:`** takes one entry per line in the form above. The longest path that fits a file wins; a file under none takes `project_kind`. An entry's kind is never `mixed` or `api-other`. A folder with nothing to count (proxy, manifests) needs no entry.

## Body

**Best files to follow**, one row per shape (list page, detail page, form, hook, service, endpoint, migration): `| Shape | Path | Notes |`. `/port-feature` reads them before it writes.

**Shared pieces**, `| Do not write | Use instead | Why |`: the project's own dialog, table, field, form state, data call and error handler.

**Layers**, `| Layer | May import | May not import |`.

**V1 habits that V2 forbids.** The validator reads this list, and uses it in place of its built-in one. One entry per line, regex in single quotes, message in double quotes:

```yaml
forbidden_patterns:
  - { regex: '<RawDialog\b', severity: fail, message: "raw dialog: use the project's dialog" }
  - { regex: 'axios\.create', severity: warn, message: "own HTTP client: use the shared one" }
```

What each stack usually forbids: `migration-frontend.md` and `migration-backend.md`.
