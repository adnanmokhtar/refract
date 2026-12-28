# Eval scorecard (append-only run history)
<!-- refract:registry — rows are added as work happens; an empty one is its correct state, not an unwritten stub -->

Each `/eval` run appends ONE dated block; it is the ONLY writer. Never edit or delete an earlier block: the newest run is compared with the one before to detect REGRESS.

## Format per run

```
### <YYYY-MM-DD> — run <N>  ·  cases: <X>  pass: <Y>  fail: <Z>  coverage: <C>%
| case            | guards                          | score        | Δ prev | verdict |
|-----------------|---------------------------------|--------------|--------|---------|
| <slug>          | <rule/convention/pattern>       | <hits/total, viol> | = / + / − / NEW | PASS / FAIL / REGRESS |

Unguarded (no case): <n> — <top few>
Stale (RETIRE): <list>  ·  Toothless: <list>
Failures fed to ai/dynamic/learnings.md: <case slugs, or "none">
```

- **coverage** = promoted units with ≥1 non-toothless guarding case ÷ total promoted units
  (`.claude/rules/*` + `ai/conventions.md` managed entries + `ai/patterns/*`).
- **Δ prev**: `=` unchanged · `+` improved · `−` REGRESS (was PASS, now FAIL) · `NEW` first run of this case.

---

## Runs

<!-- /eval appends run blocks here. No runs yet — author cases (see cases/_template.md,
     or /eval --seed) then run /eval. -->
