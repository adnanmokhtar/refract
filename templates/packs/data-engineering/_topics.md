# Data-engineering pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

Every `fallback:` is the source file itself, copied whole when the repo gives no signal. All nine other skills need `incremental-load-scan` beside them: it holds the dbt reader (`model-graph.py`) and the shared script `data-lib.sh`.

```yaml
- name: warehouse-modeler
  kind: agent
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-codebase.md § Modules (warehouse/model directories) + § Data layer (analytical tables, partition + cluster keys)
  sections: [persona, contract, how_to_work, questions, blocker, never, output_format]
  mirror_existing: true
  fallback: agents/warehouse-modeler.md
  cite_evidence: strict

- name: analytics-engineer
  kind: agent
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-idioms.md § <role:transformation-model> + _extracted-codebase.md § Modules (layer directories, reference function, materialization defaults)
  sections: [persona, contract, questions, blocker, never, output_format]
  mirror_existing: true
  fallback: agents/analytics-engineer.md
  cite_evidence: strict

- name: data-quality-auditor
  kind: agent
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-codebase.md § Tests (assertion framework + placement) + § Data layer (models, owners, freshness expectations)
  sections: [persona, contract, how_to_work, questions, blocker, never, output_format]
  mirror_existing: true
  fallback: agents/data-quality-auditor.md

- name: dag-reviewer
  kind: agent
  triggers: { signal_confirmed_any: [data-pipeline, background-jobs] }
  extracts_from: _extracted-codebase.md § Modules (orchestration definitions) + § Cross-cutting concerns (schedules, retries, pools)
  sections: [persona, contract, how_to_work, per_task_table, blocker, never, output_format]
  mirror_existing: true
  fallback: agents/dag-reviewer.md

- name: dimensional-model
  kind: pattern
  triggers: { signal_confirmed_any: [data-pipeline, reporting] }
  extracts_from: _extracted-codebase.md § Data layer (analytical tables + their keys) + _extracted-idioms.md § <role:fact-model>
  sections: [when, grain, facts_and_measures, keys_and_history, joins, shared_dimensions_and_layout, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/dimensional-model.md
  cite_evidence: strict

- name: transformation-layers
  kind: pattern
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-idioms.md § <role:transformation-model> + _extracted-codebase.md § Modules (layer directory shape)
  sections: [when, layers, how_to_store, incremental, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/transformation-layers.md

- name: data-contract
  kind: pattern
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-codebase.md § Cross-cutting concerns (external sources + their owners) + § API surface (published datasets)
  sections: [when, what_it_says, three_kinds_of_change, giving_notice, where_checked, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/data-contract.md

- name: data-quality-tests
  kind: pattern
  triggers: { signal_confirmed_any: [data-pipeline, reporting] }
  extracts_from: _extracted-codebase.md § Tests (assertion framework) + § Data layer (models + owners)
  sections: [when, four_floors, when_one_fails, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/data-quality-tests.md

- name: semantic-layer
  kind: pattern
  triggers: { signal_confirmed_any: [analytics, reporting] }
  extracts_from: _extracted-codebase.md § Modules (metric definitions / BI model files) + ai/business-domain.md (metric vocabulary)
  sections: [when, what_a_definition_holds, where_it_lives, adding_up, changing_one, what_to_look_for]
  mirror_existing: true
  fallback: ai-patterns/semantic-layer.md

- name: data-engineering-principles
  kind: rule
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-codebase.md § Data layer + § Anti-patterns + dynamic/feedback-learned.md
  sections: [hard_rule, must, must_not]
  mirror_existing: true
  fallback: rules/data-engineering-principles.md

- name: add-data-model
  kind: command
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-idioms.md § <role:transformation-model> (sibling model shape + assertion placement)
  sections: [settle_first, write_it, prove_it, output]
  fallback: commands/add-data-model.md

- name: audit-data-model
  kind: command
  triggers: { signal_confirmed_any: [data-pipeline, reporting] }
  extracts_from: _extracted-codebase.md § Data layer (analytical tables in scope)
  sections: [four_passes, report]
  dispatches: warehouse-modeler
  fallback: commands/audit-data-model.md

- name: audit-data-quality
  kind: command
  triggers: { signal_confirmed_any: [data-pipeline, reporting] }
  extracts_from: _extracted-codebase.md § Tests (assertion framework + run history) + § Data layer
  sections: [read_it_all_once, questions, severity, owned_by_other_packs, answer]
  dispatches: data-quality-auditor
  fallback: commands/audit-data-quality.md

- name: backfill-plan
  kind: command
  triggers: { signal_confirmed: data-pipeline }
  extracts_from: _extracted-codebase.md § Data layer (partitioning + incremental config) + § Modules (orchestration schedules)
  sections: [refuse_until, six_parts, checks, output]
  fallback: commands/backfill-plan.md

- name: grain-probe
  kind: skill
  triggers: { signal_confirmed_any: [data-pipeline, reporting] }
  fallback: skills/grain-probe/SKILL.md

- name: lineage-trace
  kind: skill
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  fallback: skills/lineage-trace/SKILL.md

- name: contract-diff
  kind: skill
  triggers: { signal_confirmed_any: [data-pipeline, analytics] }
  fallback: skills/contract-diff/SKILL.md

- name: warehouse-scan-audit
  kind: skill
  triggers: { signal_confirmed_any: [data-pipeline, reporting] }
  fallback: skills/warehouse-scan-audit/SKILL.md

- name: incremental-load-scan
  kind: skill
  triggers:
    grep_evidence: "(?i)(is_incremental\\(\\)|materialized\\s*=\\s*['\"]incremental|\\{%-?\\s*snapshot\\b|partitionOverwriteMode|\\.write\\.mode\\(|io\\.debezium|to_sql\\(|merge\\s+into)"
    OR_codebase_section: "the project loads data incrementally or in batches: dbt incrementals or snapshots, Spark writes, SQL/Python loaders with a watermark, CDC landing (signal-gated)"
  extracts_from: _extracted-codebase.md § Data layer (incremental models, loaders, connectors) + § Modules (scheduled writers)
  fallback: skills/incremental-load-scan/SKILL.md

- name: orchestration-scan
  kind: skill
  triggers:
    grep_evidence: "(?m)^\\s*(from|import)\\s+(airflow|dagster|prefect)\\b"
    OR_codebase_section: "the project defines Airflow DAGs, Dagster assets or Prefect flows (signal-gated)"
  extracts_from: _extracted-codebase.md § Modules (orchestration definitions) + § Cross-cutting concerns (schedules, retries)
  fallback: skills/orchestration-scan/SKILL.md

- name: data-test-scan
  kind: skill
  triggers:
    grep_evidence: "(?im)(^\\s*(data_tests|tests)\\s*:|\\bexpect_[a-z_]+|checks\\s+for\\s+\\w+|\\bdbt\\s+(build|test|run)\\b|^\\s*AUDIT\\s*\\()"
    OR_codebase_section: "the project declares data tests (dbt, Great Expectations, Soda, SQLMesh audits) or runs dbt in CI (signal-gated)"
  extracts_from: _extracted-codebase.md § Tests (data-test framework + placement) + § Data layer (models, sources, freshness)
  fallback: skills/data-test-scan/SKILL.md

- name: derived-data-scan
  kind: skill
  triggers:
    grep_evidence: "(?i)(materialized\\s+view|insert\\s+into\\s+\\S+[^;]{0,400}select[^;]{0,1200}group\\s+by|\\w+_(daily|hourly|summary|rollups?|totals|facts|stats)\\b|at\\s+time\\s+zone|convert_tz\\s*\\()"
    OR_codebase_section: "the project keeps derived data inside the app: rollup or summary tables, trigger-maintained tables, materialized views, closed-period snapshots, or time-bucket SQL (signal-gated)"
  extracts_from: _extracted-codebase.md § Data layer (rollup, summary and snapshot tables; triggers; views) + § Modules (scheduled writers)
  fallback: skills/derived-data-scan/SKILL.md

- name: extract-scan
  kind: skill
  triggers:
    grep_evidence: "(?i)(exceljs|csv-stringify|fast-csv|papaparse|csv\\.writer|to_csv\\(|openpyxl|PhpSpreadsheet|pg_dump|mysqldump|chunk\\(|export\\w*runner)"
    OR_codebase_section: "the project produces exports, sheet pushes, partner files or database dumps (signal-gated)"
  extracts_from: _extracted-codebase.md § Modules (export runners, sheet pushes, dump jobs) + § Data layer (the tables they read)
  fallback: skills/extract-scan/SKILL.md

- name: pii-copy-scan
  kind: skill
  triggers:
    grep_evidence: "(?i)(policy_tags|contains_pii|masking\\s+policy|\\{%-?\\s*snapshot\\b|anonymi[sz]e|erasure|pg_dump[^\\n]*\\|\\s*psql|createHash\\([^)]*\\)\\.update\\([^)]*email)"
    OR_codebase_section: "personal data is copied into analytical models, snapshots, rollups, exports or lower environments (signal-gated)"
  extracts_from: _extracted-codebase.md § Data layer (analytical copies, snapshots, erasure handlers) + § Cross-cutting concerns (exports, environments)
  fallback: skills/pii-copy-scan/SKILL.md

- name: data-fix
  kind: command
  triggers: { signal_confirmed_any: [data-pipeline, analytics, reporting] }
  extracts_from: _extracted-codebase.md § Data layer + § Tests (data-test framework); the closer reads the audit report it is given
  sections: [what_to_fix, stop_and_ask, loop, class_and_cure, output]
  fallback: commands/data-fix.md
```
