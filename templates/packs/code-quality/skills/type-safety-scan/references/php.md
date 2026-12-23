# Checker rules and commands that find type escapes: PHP

Read the installed version and the enabled rules first; these were checked in October 2026: PHPStan 2.2, Psalm 6. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** PHPStan level max
- **§2 non-null assertion:** `*.nonObject` at level ≥ 8
- **§3 strictness:** `level` in `phpstan.neon`
- **§4 escape type on the surface:** `mixed` by reading
- **Ratchet:** PHPStan baseline only shrinks

- `vendor/bin/phpstan analyse -l max <src>`
