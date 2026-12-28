# assertion-strength-scan: PHP

- **Lint:** phpstan-phpunit 2.0: `AssertSame*`, `alreadyNarrowedType`
- **Strict switch:** `--fail-on-risky`; without it PHPUnit 13.4 exits 0 on a risky test
