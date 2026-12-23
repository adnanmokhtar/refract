# assertion-strength-scan: PHP

## PHP

- **Case declaration · assertion shape:** `test*` / `#[Test]` · `$this->assert*`
- **Lint lane:** phpstan-phpunit 2.0: `AssertSame*`, `alreadyNarrowedType`
- **Runtime switch:** `--fail-on-risky` (13.4 exits 0 on a risky test by default)
