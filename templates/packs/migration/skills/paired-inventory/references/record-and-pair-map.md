# Recording V1, and the pair map

## Record V1 for later (solo mode)

`python3 -I scripts/pair-inventory.py --record-v1 --v1=<root> --pin=<sha> --out=<v2>/ai/migration/v1-inventory`, run only through `/migration-scan --record-v1-inventory`. One file per lane, two header lines, then rows:

```
# pair-inventory 1 · lane=I-ROUTES · side=v1 · sha=<pin> · root=<v1 root as given> · stack=laravel
# extractor=lanes_laravel.py@sha256:<16 hex> · normaliser=1 · generated=<UTC ISO> · rows=<n>
# lane	key	attrs	at	excerpt
```

A solo run checks each file: another `sha` than the pin tags its rows `stale-v1-inventory` (unconfirmed only); another extractor hash or normaliser gives `blocked (extractor changed since record; re-record)`; a wrong row count gives `blocked (record truncated)`; no file gives `blocked (no V1 tree, no recorded <lane>)`. Editing `lanes_common.py` changes the hash of the Ruby, Python, Java, JS and Go lanes; editing `lanes_node.py` changes the Supabase one too.

## The pair map

`<v2>/ai/migration/pair-map.tsv` (or `--pair-map=<file>`), written by V2's authors, read by the engine. Columns, tab-separated: `lane · v1-key · v2-key · reason [· attr=value]`. The first row is a header. `*` in a key matches any characters. A row with no reason is ignored and printed. Every row it closes is listed in the ledger under `pair-map:`.

| Row | Meaning |
|---|---|
| `I-ROUTES  <v1>  <v2>  reason` | a rename; it also carries that route's guard, rule and effect rows |
| `I-SCHEMA  col:*.user_id  col:*.tenant_id  ADR-0009` | the column renamed on every table, unique and foreign keys included |
| `prefix:/api  prefix:/v1` | V1's path prefix rewritten |
| `value:orders.update  value:orders:update` | a word in the values rewritten |
| `<v1>  -  reason`, or a reason starting `moved-to` | gone from V2 on purpose; the place it moved to still has to be read |
| `-  <v2>  reason` | V2 has it and V1 never did |
| `<key>  <key>  ADR-NNN …  attr=value` | one accepted change to exactly that V2 value; without an `ADR-NNN` it is ignored and printed |

Two V1 keys mapped onto one V2 key are merged and tagged `collided(…)`, and listed under `pair-map collision`. The ledger may print `suggested pair-map row`: a person decides, the engine never applies it.

**Paths that do not join.** When over half of V1's routes and over half of V2's are alone, the routes, guards and rules lanes stop and print the ten nearest pairs with a suggested `prefix:` row. Routes named by a rename row are still compared (`route-join`); the rest is reported `Live, unreviewed` with its count.
