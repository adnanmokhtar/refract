# Backend pack — topic specs (AUTHOR mode)

Read by `/setup-project` Phase 4.2: where extraction found a signal, the generator writes the page from these specs with `.claude/_extracted-codebase.md` and `.claude/_extracted-idioms.md`; where it did not, it copies the pack's own file named in `fallback:`.

> **Class names here are roles** (`<repository-base>`, `<service-base>`, `<controller-base>`, `<mapper-base>`), replaced by the class extraction found. A real class name of one project here misses in every other.

## Topic schema

- `name` — the filename other artifacts dispatch by. Never put the stack in it: `/add-endpoint` reads `api-reviewer` by that name, and a `<stack>-reviewer` leaves the axis unreviewed. The stack goes in the content.
- `kind` — `pattern` / `agent` / `rule` / `skill` / `command` / `convention`.
- `triggers` — evidence in `_extracted-codebase.md` that turns the topic on; none matches: SKIPPED. Role-shaped patterns only.
- `extracts_from` — the idiom block or section that supplies the content.
- `sections` — the output's H2 sections, in order; none other is added. Absent: the fallback's own shape.
- `mirror_existing` — `true` (default): a page already in the project keeps its section order and voice.
- `fallback` — the pack file copied when extraction is empty, or `stub-from-sections` for a topic that exists only to be authored.
- `cite_evidence` — `strict` (default; every claim cites file:line) or `lenient`.

> **Topic count ≠ shipped-file count, and that is deliberate.** The topics with `fallback: stub-from-sections` produce a project-specific artifact or nothing. What IS drift: a `name:` that differs from the filename others dispatch by, and a shipped `commands/`, `agents/` or `rules/` file with no entry here (`validate-pack-consistency.sh` warns on the second; nothing catches the first).

## Topics

```yaml
# ============ PATTERNS (ai/patterns/<name>.md) ============

- name: data-access
  kind: pattern
  triggers:
    role_detected: repository-base
    OR_grep_evidence: "(class|interface) +\\w*(Repository|Repo|DAO) +(extends|implements)"
  extracts_from: _extracted-idioms.md § <role:repository-base>
  sections: [overview, type_parameters, constructor_surface, class_configuration, public_protocol, automatic_behaviors, escape_hatches, examples_from_codebase, pitfalls, when_not_to_use, related]
  fallback: stub-from-sections

- name: base-service
  kind: pattern
  triggers:
    role_detected: service-base
    OR_grep_evidence: "(class|interface) +\\w*(Service|UseCase|Interactor|ApplicationService|Handler) +(extends|implements)"
  extracts_from: _extracted-idioms.md § <role:service-base>
  sections: [overview, key_methods, configuration_properties, constructor, create_flow, update_flow, delete_flow, override_hooks, collaborators, pitfalls, when_not_to_use, related]
  fallback: stub-from-sections

- name: controller
  kind: pattern
  triggers:
    role_detected: controller-base
    OR_grep_evidence: "(class|interface) +\\w*(Controller|RestController|Resource|View|Endpoint) +(extends|implements)|@(Controller|RestController|RequestMapping|router\\.)"
    OR_codebase_section: "API surface"
  extracts_from: _extracted-codebase.md § API surface + _extracted-idioms.md § <role:controller-base> (if any)
  sections: [overview, structure, response_envelope, error_mapping, auth_decorators, request_validation, examples, pitfalls, related]
  fallback: stub-from-sections

- name: mapper
  kind: pattern
  triggers:
    role_detected: mapper-base
    OR_grep_evidence: "(class|interface) +\\w*(Mapper|Transformer|Serializer|Adapter) +(extends|implements)"
  extracts_from: _extracted-idioms.md § <role:mapper-base> + _extracted-codebase.md § Modules (sample mapper files, if any)
  sections: [overview, type_parameters, methods, when_to_inject_dependencies, examples, pitfalls, related]
  fallback: stub-from-sections

- name: dto-validation
  kind: pattern
  triggers:
    grep_evidence: "@IsString\\(\\)|@IsNotEmpty\\(\\)|class-validator|pydantic|marshmallow"
  extracts_from: _extracted-codebase.md § Conventions + sample DTOs
  sections: [overview, decorator_conventions, nested_validation, translation_dtos, error_messages, examples, pitfalls]
  fallback: stub-from-sections

- name: error-handling
  kind: pattern
  triggers:
    grep_evidence: "extends.*Exception|extends.*Error|HttpException|class.*Error\\("
  extracts_from: _extracted-codebase.md § "Error handling" (auto-detected base error class) + sample exception files
  sections: [the_mapper_in_this_order, status_mapping, field_level_validation_errors, log_once]
  fallback: ai-patterns/error-handling.md

- name: multi-tenancy
  kind: pattern
  triggers:
    signal_confirmed: multi-tenant
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" § multi-tenant + tenant resolution code
  sections: [resolution_chain, by_construction]
  fallback: ai-patterns/multi-tenancy.md

- name: caching-strategy
  kind: pattern
  triggers:
    grep_evidence: "@Cacheable|cache\\.(get|set)|getOrSet|Cache::|redis|memcached|fastcache|cachetools"
  extracts_from: _extracted-codebase.md (cache layer detection) + sample usages
  sections: [what_not_to_cache]
  fallback: ai-patterns/caching-strategy.md

- name: api-versioning
  kind: pattern
  triggers:
    grep_evidence: "/v1/|/v2/|@Version\\(|api_version|version_prefix|-[Aa]pi-[Vv]ersion|[Ss]tripe-[Vv]ersion|anthropic-version|pinned_version|version_pin"
  extracts_from: _extracted-codebase.md § "API surface" (route prefix analysis + the version-resolution site: header parse → fallback)
  sections: [choose_the_scheme_once_in_an_adr, where_the_version_lives, retiring_a_version]
  fallback: ai-patterns/api-versioning.md

- name: api-contract
  kind: pattern
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § "API surface" + sample controller + DTOs
  sections: [response_envelope, resource_naming_and_url_structure, evolution_rules, bulk_batch_endpoints, field_selection_expansion, size_and_compression, publishing_the_contract_the_first_delivery]
  fallback: ai-patterns/api-contract.md

- name: request-validation
  kind: pattern
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § "API surface" (handlers + write paths) + § Conventions (validation lib) + sample DTOs + _extracted-idioms.md (boundary/allow-list primitive)
  sections: [the_order, what_is_checked, per_stack]
  fallback: ai-patterns/request-validation.md

- name: rate-limiting
  kind: pattern
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § "API surface" (public/expensive endpoints) + _extracted-idioms.md (limiter lib if any) + cache/Redis config
  fallback: ai-patterns/rate-limiting.md

- name: conditional-requests
  kind: pattern
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § "API surface" (mutable resources + version/updated_at/row_version columns)
  fallback: ai-patterns/conditional-requests.md

- name: pagination
  kind: pattern
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § "API surface" (list endpoints + sort/filter columns + existing pagination primitive)
  sections: [rules]
  fallback: ai-patterns/pagination.md

- name: response-streaming
  kind: pattern
  triggers:
    grep_evidence: "StreamingResponse|StreamableFile|StreamingHttpResponse|ActionController::Live|StreamingResponseBody|text/event-stream|application/x-ndjson|http\\.Flusher|@Sse\\(|res\\.write\\(|/export|/download|/report"
  extracts_from: _extracted-codebase.md § "API surface" (export/report/large-result endpoints) + _extracted-idioms.md (streaming primitive)
  fallback: ai-patterns/response-streaming.md

- name: async-job-offload
  kind: pattern
  triggers:
    grep_evidence: "BullMQ|Sidekiq|Celery|ActiveJob|Hangfire|@Async|asynq|Dramatiq|\\bRQ\\b|202|Accepted|/jobs/|enqueue|ShouldQueue"
  extracts_from: _extracted-codebase.md § "API surface" (slow/expensive endpoints) + _extracted-idioms.md (job runner/queue) + § "Background jobs"
  fallback: ai-patterns/async-job-offload.md

- name: webhook-flow
  kind: pattern
  triggers:
    grep_evidence: "webhook|x-signature|x-hub-signature|stripe-signature|svix|verifyHmac|timingSafeEqual|compare_digest|raw_post|rawBody|event\\.id"
  extracts_from: _extracted-codebase.md § "API surface" (webhook endpoints + signature verification + outbound delivery/retry) + _extracted-idioms.md (queue for enqueue-then-ack)
  sections: [receiving, sending]
  fallback: ai-patterns/webhook-flow.md

- name: transaction-boundary
  kind: pattern
  triggers:
    grep_evidence: "@Transactional|db\\.transaction|beginTransaction|Ecto\\.Multi|unit_of_work|SELECT .*FOR UPDATE|BEGIN;|session\\.begin|with_transaction|row_version|@Version|lock_version"
  extracts_from: _extracted-codebase.md § "Data access" (transaction primitive + ORM + locking) + _extracted-idioms.md (unit-of-work / repository shape)
  fallback: ai-patterns/transaction-boundary.md

- name: file-upload
  kind: pattern
  triggers:
    grep_evidence: "multipart/form-data|createReadStream|UploadFile|MultipartFile|CarrierWave|ActiveStorage|presigned|putObject|multer|busboy|formidable|StreamedResponse.*upload|magic.?bytes|file-type"
  extracts_from: _extracted-codebase.md § "API surface" (upload endpoints + storage adapter) + _extracted-idioms.md (object-storage / presigned flow)
  sections: [the_three_upload_shapes_and_what_each_one_moves]
  fallback: ai-patterns/file-upload.md

- name: agent-callable-api   # callers that moved from people to agents leave no code shape: add this topic by hand
  kind: pattern
  triggers:
    grep_evidence: "modelcontextprotocol|FastMCP|McpServer|mcp\\.server|@mcp\\.tool|list_tools|call_tool|ToolAnnotations|inputSchema|input_schema|tool_choice|tool_use|function_call|\\.mcp\\.json|well-known/oauth-protected-resource"
  extracts_from: _extracted-codebase.md § "API surface" (tool/endpoint definitions, auth scheme, response DTOs) + _extracted-idioms.md (schema/validation lib, error envelope)
  sections: [the_description, the_input, the_error, the_answer, what_it_can_destroy, who_is_calling, do_not_expose_it_when]
  fallback: ai-patterns/agent-callable-api.md

- name: parallel-io
  kind: pattern
  triggers:
    runtime_supports_async: true
    OR_grep_evidence: "Promise\\.all|Promise\\.allSettled|Bluebird\\.map|p-limit|asyncio\\.gather|asyncio\\.Semaphore|errgroup|CompletableFuture|Parallel\\.ForEachAsync|StructuredTaskScope|pmap|Task\\.async_stream"
  extracts_from: _extracted-idioms.md § Concurrency + _extracted-codebase.md § "Performance hot paths" + sample bounded-fanout helper (if any) + DB pool config
  sections: [converting_a_loop, traps]
  fallback: ai-patterns/parallel-io.md

# ============ AGENTS (.claude/agents/<name>.md) ============

- name: api-architect
  kind: agent
  triggers:
    primary_framework_detected: true
  extracts_from: _extracted-codebase.md (stack + conventions + base classes) + _extracted-idioms.md (all)
  sections: [contract, read, what_gets_missed, what_you_produce]
  fallback: agents/api-architect.md

- name: api-reviewer
  kind: agent
  triggers:
    primary_framework_detected: true
  extracts_from: _extracted-codebase.md § "API surface" (the bootstrap: adapter, pipe, filters, interceptors, serializer) + _extracted-idioms.md (all)
  sections: [contract, detectors, refute, axis_ownership, output]
  fallback: agents/api-reviewer.md

- name: bug-investigator
  kind: agent
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § Modules + § Tests + § Anti-patterns
  sections: [contract, find_the_cause, find_the_others_before_the_fix, output]
  fallback: agents/bug-investigator.md

- name: endpoint-tester
  kind: agent
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" + sample DTOs
  sections: [contract, never, pick_the_cases, output]
  fallback: agents/endpoint-tester.md

- name: websocket-engineer
  kind: agent
  triggers:
    signal_confirmed: real-time
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" § real-time + WS handler files
  sections: [contract, read, choose_the_transport_the_first_row_that_decides, ask_of_every_design_and_diff, output]
  fallback: agents/websocket-engineer.md

# ============ RULES (.claude/rules/<name>.md) ============

- name: backend-principles
  kind: rule
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § Conventions + § Anti-patterns + _extracted-idioms.md (all)
  fallback: rules/backend-principles.md

- name: migration-backend
  kind: rule
  triggers:
    migration_layout_detected: true
  extracts_from: _extracted-codebase.md § Stack + § Layering + _extracted-idioms.md (full)
  sections: [backend_transposition_trap_fingerprints, di_markers, backend_audit_axes]
  fallback: rules/migration-backend.md

- name: database
  kind: rule
  triggers:
    orm_detected: true
  extracts_from: _extracted-codebase.md § "Data model" + _extracted-idioms.md § (repo base class)
  sections: [project_specific_first, queries_through_repository, never_inject_dataSource, parameterized_queries, soft_delete_filter, tenant_filter, examples_anti_patterns]
  fallback: stub-from-sections

- name: dtos-mappers
  kind: rule
  triggers:
    dto_pattern_detected: true
  extracts_from: _extracted-codebase.md § Conventions + sample DTOs + Mapper idiom
  sections: [project_specific_first, dto_validation_decorators_in_use, mapper_dependencies, no_business_logic_in_dto_mapper, translation_dto_shape, examples]
  fallback: stub-from-sections

- name: controllers
  kind: rule
  triggers:
    controller_pattern_detected: true
  extracts_from: _extracted-codebase.md § "API surface"
  sections: [project_specific_first, response_envelope_in_use, auth_decorators_required, request_types_constraint, no_business_logic, examples]
  fallback: stub-from-sections

- name: events
  kind: rule
  triggers:
    grep_evidence: "EventEmitter|@EventPattern|emit\\(|@OnEvent|publish\\(|@EventHandler|@MessagePattern|django\\.dispatch|signals\\.send|ActiveSupport::Notifications"
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" + sample event handlers
  sections: [project_specific_first, intra_app_vs_cross_app, payload_constraints, handler_isolation, payload_security, testing]
  fallback: stub-from-sections

- name: concurrency-discipline
  kind: rule
  triggers:
    runtime_supports_async: true
    OR_grep_evidence: "async (function|def)|async \\w+ \\(|func .* \\(ctx context\\.Context"
  extracts_from: _extracted-idioms.md § Concurrency + _extracted-codebase.md § "Performance hot paths" + DB pool config + 3rd-party client config
  fallback: rules/concurrency-discipline.md

# ============ COMMANDS (.claude/commands/<name>.md) ============

- name: add-module
  kind: command
  triggers:
    module_per_feature_layout: true
  extracts_from: _extracted-codebase.md § Modules + § Conventions + _extracted-idioms.md (full layer set)
  sections: [steps, gate, output]
  fallback: commands/add-module.md

- name: add-endpoint
  kind: command
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" + sample controller + DTOs
  sections: [steps, production_readiness_gate, output]
  fallback: commands/add-endpoint.md

- name: add-feature
  kind: command
  triggers:
    always: true
  extracts_from: _extracted-codebase.md § Modules + § Architecture
  sections: [when_it_is_missing]
  fallback: commands/add-feature.md

- name: fix-bug
  kind: command
  triggers:
    always: true
  extracts_from: _extracted-codebase.md (full) + bug-investigator agent
  sections: [a_bug_or_a_recorded_rule, size_then_sensitivity, on_the_backend, reproduce_then_name_the_cause, the_failing_test_then_the_least_fix, the_same_fault_elsewhere_at_every_size, checks_once_one_review, close]
  fallback: commands/fix-bug.md

- name: endpoint-test
  kind: command
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" + dev server start command (from package.json scripts)
  fallback: commands/endpoint-test.md

- name: endpoint-test-method
  kind: skill
  triggers:
    api_surface_detected: true
  fallback: skills/endpoint-test-method/SKILL.md

- name: api-consistency-audit
  kind: skill
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-idioms.md § "API conventions" + ai/api-conventions.md + OpenAPI spec
  sections: [run, the_22_fingerprints, output, rules_for_the_fix]
  fallback: skills/api-consistency-audit/SKILL.md

- name: edge-error-scan
  kind: skill
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" (framework, adapter, ORM and their versions) + the global filter / error middleware / exception handler files
  fallback: skills/edge-error-scan/SKILL.md

- name: validation-boundary-scan
  kind: skill
  triggers:
    api_surface_detected: true
    OR_grep_evidence: "\"(class-validator|zod|joi|yup|valibot|ajv|fastify)\"\\s*:|^\\s*(pydantic|djangorestframework|fastapi)\\b|spring-boot-starter-validation|gin-gonic/gin|labstack/echo|FluentValidation"
  extracts_from: _extracted-codebase.md § "API surface" (the validation pipe or middleware and its options) + sample DTOs
  fallback: skills/validation-boundary-scan/SKILL.md

- name: http-contract-scan
  kind: skill
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" (framework, adapter and router versions; the pagination kernel, idempotency store and HTTP-client wrapper) + the committed OpenAPI spec and its CI diff step
  fallback: skills/http-contract-scan/SKILL.md

- name: wire-format-scan
  kind: skill
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" (the serializer and its settings, the ORM and driver versions, the process time zone) + response DTOs, mappers and producer wrappers
  fallback: skills/wire-format-scan/SKILL.md

- name: job-lifecycle-scan
  kind: skill
  triggers:
    OR_grep_evidence: "\"(bullmq|bull|@nestjs/schedule|cron|node-cron|node-schedule|agenda|bree|pg-boss|graphile-worker)\"\\s*:|^\\s*(celery|apscheduler|rq|dramatiq|huey|arq)\\b|gem\\s+[\"'](sidekiq|good_job|solid_queue|resque|delayed_job)[\"']|\"laravel/framework\"|robfig/cron|hibiken/asynq|spring-boot-starter-quartz|@Scheduled\\(|BackgroundTasks"
  extracts_from: _extracted-codebase.md § "API surface" + the queue and scheduler modules (library versions, the base processor and scheduler wrapper, the producer wrapper, the process TZ)
  fallback: skills/job-lifecycle-scan/SKILL.md

- name: state-transition-scan
  kind: skill
  triggers:
    OR_grep_evidence: "\"(xstate|javascript-state-machine|typescript-fsm|robot3)\"\\s*:|^\\s*(transitions|python-statemachine|django-fsm)\\b|gem\\s+[\"'](aasm|state_machines|statesman)[\"']|symfony/workflow|spatie/laravel-model-states|looplab/fsm|qmuntal/stateless|spring-statemachine|PackageReference Include=\"Stateless\""
  extracts_from: _extracted-codebase.md § "API surface" + the machine definitions and the state graph (business pack's @workflow-integrity, ai/business-flows.md)
  fallback: skills/state-transition-scan/SKILL.md

- name: api-snapshot
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "API surface" (the OpenAPI generator or the committed spec, its path, the CI diff step)
  fallback: skills/api-snapshot/SKILL.md

- name: debug-tenant
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" § multi-tenant (tenant resolution, scoping filter, cache keys)
  fallback: skills/debug-tenant/SKILL.md

- name: env-diff
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (the env schema or config loader and the .env.example path)
  fallback: skills/env-diff/SKILL.md

- name: module-scaffold
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules + _extracted-idioms.md § DI / module wiring (the declared layers, the base classes, the test layout)
  fallback: skills/module-scaffold/SKILL.md

- name: backend-audit
  kind: command
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" (server roots, the bootstrap and its wiring, framework/adapter/validator/ORM versions, the spec and its CI step, jobs and schedules, the e2e harness)
  sections: [how_to_run, the_questions, proof, report]
  fallback: commands/backend-audit.md

- name: backend-fix
  kind: command
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § "API surface" (the bootstrap, the e2e harness and its database engine)
  sections: [before_the_first_edit, stop_and_ask_first, the_loop_for_each_finding, finish]
  fallback: commands/backend-fix.md

- name: log-tail
  kind: command
  triggers:
    logger_lib_detected: true
  extracts_from: _extracted-codebase.md (logger lib + log file paths)
  fallback: commands/log-tail.md

- name: log-tail-method
  kind: skill
  triggers:
    logger_lib_detected: true
  fallback: skills/log-tail-method/SKILL.md

- name: trace-flow
  kind: command
  triggers:
    api_surface_detected: true
  extracts_from: _extracted-codebase.md § Modules + § "API surface" (layer chain: adapter → service → repository)
  sections: [steps, output]
  fallback: commands/trace-flow.md

- name: refactor
  kind: command
  triggers:
    always: true
  extracts_from: _extracted-idioms.md § DI / module wiring
  sections: [pack_overlay_backend]
  fallback: commands/refactor.md

- name: analyze-module
  kind: command
  triggers:
    module_per_feature_layout: true
  extracts_from: _extracted-codebase.md § Modules
  sections: [steps, output]
  fallback: commands/analyze-module.md
```

## How generators consume this file

For each topic whose `triggers` match:

1. Put the project's class names in place of the roles; never into `name:`.
2. The target exists and `mirror_existing` is true: read it, and write inside its skeleton.
3. Write each section from the `extracts_from` source, citing `<path>:<line>` under `strict`.
4. No signal for a section: leave it out, with `<!-- TODO: re-author from extraction once <reason> -->`. No signal for the topic: `cp <fallback> <target>` and Phase 4.6 path injection.
5. Then check the output for prose with no project fact in it, missing citations, and contradictions with `_extracted-codebase.md`.

A new topic: `triggers` that fire only where it matters, `fallback:` the live file, never a second copy.
