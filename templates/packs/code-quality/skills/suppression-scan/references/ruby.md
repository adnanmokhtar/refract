# How this stack suppresses, and how to see behind it: Ruby

Read the installed version and the enabled rules first; these were checked in October 2026: RuboCop 1.91 (+ rubocop-rails). Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `# rubocop:disable <Cop>`
- **Unsuppressed re-run (the proof):** the comment deleted in a scratch copy
- **Unused / reason checks:** `Lint/RedundantCopDisableDirective`, `Lint/MissingCopEnableDirective`
- **Config that silences (§3):** `.rubocop_todo.yml`, `Exclude:`
