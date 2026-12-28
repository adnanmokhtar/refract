# type-safety-scan: PHP

Checked in October 2026: PHPStan 2.2, Psalm 6.

- **§1:** PHPStan level max
- **§2:** `*.nonObject` at level ≥ 8
- **§3:** `level` in `phpstan.neon`
- **§4:** `mixed` by reading
- **Ratchet:** PHPStan baseline only shrinks
- `vendor/bin/phpstan analyse -l max <src>`
