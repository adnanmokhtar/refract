# Database pack — topic specs (AUTHOR mode)

Schema + semantics: see `~/.claude/templates/packs/backend/_topics.md`.

No `_examples/` ships: every `fallback:` is the live source file, so a copy can never drift from it.

```yaml
- name: schema-architect
  kind: agent
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md § "Data model" + § "Cross-cutting concerns" + db engine AND VERSION (FK auto-indexing, timestamp semantics and the cascade/LOCK=NONE trade differ per engine) + any declared retention/compliance policy (absent one, retention ships as <TBD>, never invented)
  sections: [halts, contract, read_first, per_table_decisions, migration_plan, output_format]
  fallback: agents/schema-architect.md
  cite_evidence: strict

- name: schema-reviewer
  kind: agent
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md § "Data model" + § Anti-patterns + db engine AND VERSION (the concurrent-write-safety table is per-engine and keyed on operation class, not row count)
  sections: [halts, contract, method, detector_owners, migration_bar, sibling_boundary, output_format]
  fallback: agents/schema-reviewer.md

- name: query-optimizer
  kind: agent
  triggers: { orm_detected: true }
  extracts_from: _extracted-idioms.md § (repo base class) + _extracted-codebase.md (slow query log if present) + db engine AND VERSION (plan vocabulary and the online index-build path are engine-specific) + whether pg_stat_statements / performance_schema digest stats are available (the worth-it verdict needs them)
  sections: [halts, contract, sibling_boundary]   # its method is lenses/query.md
  fallback: agents/query-optimizer.md

- name: database-optimizer
  kind: agent
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md § "Data model" (biggest tables by bytes) + db engine AND VERSION + host RAM/storage class + where the LIVE config is read from (parameter group / postgresql.conf / my.cnf) — every finding cites the current value and its source
  sections: [halts, contract, read_first, ordered_questions_per_engine, sibling_boundary, hard_stops, output_format]
  fallback: agents/database-optimizer.md

- name: indexing-strategy
  kind: pattern
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md § "Data model" + sample migrations + § "Data model" (engine + version — the worth-it inputs and the FK-index behaviour are engine-specific)
  sections: [worth_it_verdict, index_shape_choice, what_NOT_to_index, foreign_key_index_behaviour, detect_existing_problems]
  mirror_existing: true
  fallback: ai-patterns/indexing-strategy.md

- name: migrations
  kind: pattern
  triggers: { migration_dir_detected: true }
  extracts_from: _extracted-codebase.md (migration tool + dir + recent migrations + db engine AND VERSION — the operation class of every statement below is version-specific) + _extracted-idioms.md (repo base if migrations affect tenant filter)
  sections: [checklist, expand_contract_sequences, batched_fill, index_builds_per_engine, definition_lock_and_timeout, column_with_default, forbidden]
  mirror_existing: true
  fallback: ai-patterns/migrations.md

- name: sharding-partitioning
  kind: pattern
  triggers: { signal_confirmed: multi-tenant, OR: { entity_count_above: 30 } }
  extracts_from: _extracted-codebase.md § "Data model" (largest tables + their primary/unique keys — the unique-key check below cannot be answered without them) + ai/decisions/ (existing partitioning or sharding ADR if any)
  sections: [unique_key_constraint_check, what_partitioning_buys, operational_cost, sharding_threshold_signals]
  fallback: ai-patterns/sharding-partitioning.md

- name: transaction-isolation
  kind: pattern
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md (db engine + version) + _extracted-idioms.md § (repo base / unit-of-work) + hot read-modify-write paths (balance/inventory/counter/job-queue)
  sections: [choose_the_guard, isolation_levels, retry_on_serialization_failure, deadlock_avoidance, keep_it_short, one_handle, row_locks_by_layer]
  mirror_existing: true
  fallback: ai-patterns/transaction-isolation.md

- name: data-retention-pii
  kind: pattern
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md § "Data model" (PII-bearing tables + FK graph) + migration history (retention/partition schemes) + db engine
  sections: [label, expire, erase_or_scrub_and_fk_walk, forgotten_copies, encryption]
  mirror_existing: true
  fallback: ai-patterns/data-retention-pii.md

- name: full-text-search
  kind: pattern
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md (db engine + version) + text columns + search endpoints (LIKE '%..%' usages)
  sections: [fts_primitive_and_index, maintenance_rule, fuzzy_trgm, mysql_fulltext, graduate_to_external, review_checks]
  mirror_existing: true
  fallback: ai-patterns/full-text-search.md

- name: connection-pooling
  kind: pattern
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md (db engine + server max_connections) + _extracted-idioms.md (driver/pool config) + deploy topology (instance/replica count)
  sections: [sizing_arithmetic, every_setting, pooler_modes, serverless, symptoms, by_layer]
  mirror_existing: true
  fallback: ai-patterns/connection-pooling.md

- name: read-replicas
  kind: pattern
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md (db engine + version + replication mode) + read/write routing config + read-heavy query paths
  sections: [sort_the_reads, read_your_writes, lag, failover, by_layer]
  mirror_existing: true
  fallback: ai-patterns/read-replicas.md

# The topic's name must equal the rule file's: validate-pack-consistency check 5 looks for it.
- name: database-principles
  kind: rule
  triggers: { orm_detected: true }
  extracts_from: _extracted-idioms.md § (repo base) + _extracted-codebase.md § Conventions + § "Data model" (engine + version — every Must-not below is engine-conditional)
  sections: [must]
  mirror_existing: true
  fallback: rules/database-principles.md

- name: add-migration
  kind: command
  triggers: { migration_tool_detected: true }
  extracts_from: _extracted-codebase.md (migration tool + naming + dir + db engine AND VERSION — Phase 2 classifies by operation class, which is version-specific)
  sections: [read, class_each_statement, choose_the_steps, write, prove, gate, report]
  fallback: commands/add-migration.md

- name: db-audit
  kind: command
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md § "Data model" + entry points + ORM, engine AND VERSION (several classes are a different check per engine, not a translation) + whether a non-production database is reachable (the live lane)
  sections: [scope, questions_by_kind_of_file, refute, live_lane, output]
  fallback: commands/db-audit.md

- name: db-fix
  kind: command
  triggers: { orm_detected: true }
  fallback: commands/db-fix.md

- name: optimize-query
  kind: command
  triggers: { orm_detected: true }
  extracts_from: _extracted-codebase.md (db engine + query analysis tool)
  sections: [real_query, baseline, cause, index_verdict, change_and_prove, output]
  fallback: commands/optimize-query.md

- name: migration-review
  kind: command
  triggers: { migration_tool_detected: true }
  extracts_from: _extracted-codebase.md (migration tool + recent migrations + db engine AND VERSION — a verdict asserts an operation class, which is version-specific)
  sections: [gather, detect, what_no_linter_sees, severity, refute, output]
  fallback: commands/migration-review.md

- name: schema-diff
  kind: skill
  triggers: { orm_detected: true }
  fallback: skills/schema-diff/SKILL.md

- name: migration-rehearsal
  kind: skill
  triggers: { migration_tool_detected: true }
  fallback: skills/migration-rehearsal/SKILL.md

- name: migration-safety
  kind: skill
  triggers: { migration_tool_detected: true }
  extracts_from: _extracted-codebase.md (migration tool + runner transaction config + recent migrations + db engine AND VERSION — every op class is engine- and version-specific)
  fallback: skills/migration-safety/SKILL.md
  cite_evidence: strict

- name: schema-consistency-audit
  kind: skill
  triggers: { db_introspection_available: true }
  extracts_from: _extracted-idioms.md § "Schema conventions" + ai/schema-conventions.md + migration history
  fallback: skills/schema-consistency-audit/SKILL.md
  cite_evidence: strict

# Detector skills: each folder is copied whole (SKILL.md, scripts/, references/).
- name: n-plus-one-scan
  kind: skill
  triggers: { always: true }   # raw-driver repos (pg, mysql2, Knex) have no ORM and still loop queries; an absent lane reports N/A
  fallback: skills/n-plus-one-scan/SKILL.md

- name: query-shape-scan
  kind: skill
  triggers: { always: true }   # raw SQL strings are a lane of their own; a repo with no data access reports each class N/A
  fallback: skills/query-shape-scan/SKILL.md

- name: index-coverage-scan
  kind: skill
  triggers: { always: true }   # its schema map reads migrations and schema.sql, so raw-SQL repos are a lane; no schema reports N/A
  fallback: skills/index-coverage-scan/SKILL.md   # scripts/schema-map.py beside it is read by the other schema detectors

- name: schema-integrity-scan
  kind: skill
  triggers: { always: true }   # same schema map; a repo with no tables reports each class N/A
  fallback: skills/schema-integrity-scan/SKILL.md

- name: transaction-scan
  kind: skill
  triggers: { always: true }   # a raw BEGIN on a pg client is a lane too; a repo that never opens a transaction reports each class N/A
  fallback: skills/transaction-scan/SKILL.md

- name: connection-config-scan
  kind: skill
  triggers: { always: true }   # pool, replica and timeout terms live in env, compose and manifests, not only in ORM config; no database reports N/A
  fallback: skills/connection-config-scan/SKILL.md
```
