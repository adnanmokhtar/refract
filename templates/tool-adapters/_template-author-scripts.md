# After editing Refract's own templates

Two checks read `commands/`, `templates/packs/*/commands/`, `templates/snippets/` and `templates/governance/`. `scripts/audit-setup.sh` runs them as C2f and C2g. By hand, from the repo root:

```bash
./scripts/audit-stack-leakage.sh --repo-root="$(pwd)"
./scripts/audit-command-dry.sh
```

- **Stack leakage**: a page for every project names several stacks, or a `<TBD:…>` placeholder, never one stack alone.
- **Command repeats**: link these instead of pasting them.

| Instead of writing | Link |
|---|---|
| SOLID and clean-code rules | [`core-discipline.md`](../governance/core-discipline.md) |
| the list of files to read first | [`phase-3-always-reads.md`](../snippets/phase-3-always-reads.md) |
| how to search for vague words | [`hand-wave-grep.md`](../snippets/hand-wave-grep.md) |
| a table that sends a request to the right command | [`intent-gate-skeleton.md`](../snippets/intent-gate-skeleton.md) |
| the stop on signal names that differ | [`instrumentation-parity.md`](../snippets/instrumentation-parity.md) |

Pack commands link `../../../snippets/`. `scripts/apply-study-decisions.sh` rewrites that to `../templates/snippets/` when it copies them to a project, where `templates/repo-baseline/.claude/templates/` puts the pages.
