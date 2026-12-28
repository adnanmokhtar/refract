# Dependencies with traps

Libraries whose docs hide a trap, or whose behaviour or version caused a real bug. Read when code that calls one misbehaves, and before upgrading one.

## Format per entry

```
## <package@version-range>
Trap: <one-line summary>
Discovered: <YYYY-MM-DD> by <person / incident #>
Workaround: <what we do instead>
Sample location: `<file:line where the workaround lives>`
Tracking: <upstream issue link if relevant>
```

An entry the upstream fixed is marked RESOLVED with the fixing version; re-check every entry of a package when you upgrade it.

## Entries

<none yet>

## Environment variables

| Variable | Required | Default | What breaks without it |
|---|---|---|---|
| `<NAME>` | <yes / no> | <value or none> | <...> |
