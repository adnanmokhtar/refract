# mutation-probe: Ruby

## Ruby

- **Tool:** mutant 0.16.2
- **Diff-scoped run:** `bundle exec mutant run --use rspec --usage opensource --since <base> -- 'App*'`
- **Survivor in the report:** alive mutations
- **Trap:** **commercial licence for private code** (`--usage opensource` is for public repositories only) → `blocked (licence)` unless the repo holds one
