# Checker rules and commands that find type escapes: Ruby

Read the installed version and the enabled rules first; these were checked in October 2026: Sorbet. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** `T.cast`, `T.unsafe` by reading
- **§2 non-null assertion:** `T.must` by reading
- **§3 strictness:** `# typed:` sigil per file
- **§4 escape type on the surface:** `T.untyped` in `sig`
- **Ratchet:** no rule: the script's group and reading
