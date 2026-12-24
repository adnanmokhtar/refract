# Contract template

Copy the headings exactly: `validate-migration-artifacts.sh` looks for them. Standard tier keeps Inputs, Outputs and Known V1 bugs.

```markdown
# Contract: <feature>

> V1 entry point: `<v1-path:line>`
> V1 commit pinned: `<sha>`
> Author: <name> | Reviewed: <name> | Date: <iso>

## Inputs
- `<name>`: <type>, <limits>, default `<d>`, checked at `<path:line>`: `<line>`. Empty, null, too long, malformed: <what V1 does>.
- Who may call: <role, ability, owner or tenant rule> `<path:line>`.

## Outputs
### Happy path
- Shape and each field's source, for example `total` = lines + tax, rounded per line `<path:line>`.
### Error path: <name>
- Trigger; status, body, code; log or metric; effects already done; effects skipped. One block per error path.

## Side effects
- Database: table, columns, when, repeat key. Outside calls: address, when, timeout, retry. Queue: name, shape, order needed. Cache: keys, lifetime, cleared by. Files. Logs and metrics another system reads.

## Business rules
- **Rule-001 <name>**: <rule>. Source `<path:line>`: `<line>`. Test `<path:line>` or "no test". Origin <commit or issue>.

## Invariants
- Order, repeat safety, all-or-nothing, retries, what happens when two run at once, tenant scope, unique keys.

## Performance characteristics
- p50, p95, p99 with their source; queries and outside calls per call; highest load seen.

## Caller assumptions
- `<consumer path:line>` relies on <what it can see>.

## Edge cases
- Empty, null, too long, malformed, two at once with one key, a dependency slow or down: <what V1 does> `<path:line>`.

## Known V1 bugs
- **Bug-001** <what>, <link>. Decision: **preserve** (who depends on it, `<path:line>`) or **fix** (ADR-NNN, its own PR after cutover).

## Open questions
- <for the migration owner>
```
