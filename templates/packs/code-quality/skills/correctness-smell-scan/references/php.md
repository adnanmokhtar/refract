# Rules and commands that find logic bugs: PHP

Read the installed version and the enabled rules first; these were checked in October 2026: PHPStan 2.2 (+ strict-rules; larastan on Laravel). Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** `method.resultUnused`, `function.resultUnused`
- **§2 equality, logic, regex:** strict-rules `equal.notAllowed`
- **§3 shared or captured state:** no rule: the script's group and reading
- **§4 numbers, bounds, order:** no rule: the script's group and reading
- **§5 switch, fallthrough:** `match.unhandled`
- **§6 time, locale, text:** no rule: the script's group and reading
- **§7 breakpoints:** no rule: the script's group and reading

- `vendor/bin/phpstan analyse -l 9 src`
