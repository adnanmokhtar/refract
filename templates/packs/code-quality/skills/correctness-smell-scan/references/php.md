# correctness-smell-scan: PHP

Checked in October 2026: PHPStan 2.2 (+ strict-rules; larastan on Laravel). A class not listed has no rule here: read.

- **§1:** `method.resultUnused`, `function.resultUnused`
- **§2:** strict-rules `equal.notAllowed`
- **§5:** `match.unhandled`
- `vendor/bin/phpstan analyse -l 9 src`
