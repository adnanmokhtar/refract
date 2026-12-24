# Security pack — topic specs (AUTHOR mode)

The pack's own files are short and fit any stack, so each is its own fallback.

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

```yaml
- name: security-auditor
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" + § Auth + § "Anti-patterns" + ai/failures/_index.md if exists
  sections: [method, contract, halt_conditions, what_to_judge, the_production_bar, output, lenses]
  fallback: agents/security-auditor.md

- name: api-security-reviewer
  kind: agent
  triggers: { api_surface_detected: true }
  extracts_from: _extracted-codebase.md § "API surface" (endpoints + OpenAPI/GraphQL + object-ownership + role gates)
  sections: [contract, halt_conditions, before_you_start, checklist_owasp_api_security_top_10_2023, what_refutes_a_finding, output]
  fallback: agents/api-security-reviewer.md

- name: llm-security-reviewer
  kind: agent
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (prompt assembly + tool/function calling + RAG + output sinks + agent loops)
  sections: [contract, judge_mode_over_llm_trust_scan_and, halt_conditions, before_you_start, checklist_owasp_top_10_for_llm_applications, what_refutes_a_finding, output]
  fallback: agents/llm-security-reviewer.md
  cite_evidence: strict

- name: auth-reviewer
  kind: agent
  triggers: { auth_scheme_detected: true }
  extracts_from: _extracted-codebase.md § Auth + sample guards/middleware
  sections: [contract, halt_conditions, before_you_start, authn_checklist, authz_checklist, attack_surface, what_refutes_a_finding, output]
  fallback: agents/auth-reviewer.md

- name: tenant-isolation-reviewer
  kind: agent
  triggers: { signal_confirmed: multi-tenant }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" § multi-tenant + _extracted-idioms.md (repo base — auto-tenant-filter)
  sections: [contract, halt_conditions, before_you_start, probe_kit, what_is_easy_to_miss, grading_the_below_app_layer, output]
  fallback: agents/tenant-isolation-reviewer.md

- name: data-privacy-reviewer
  kind: agent
  triggers: { signal_confirmed_any: [compliance, pii, payment] }
  extracts_from: _extracted-codebase.md § "Data model" (PII/PHI fields + classification tags) + § "Cross-cutting concerns" § compliance + collection/log/analytics/third-party-SDK sinks + configured jurisdiction(s)
  sections: [contract, halt_conditions, before_you_start, checklist, the_duty_to_cite, what_refutes_a_finding, output]
  fallback: agents/data-privacy-reviewer.md
  cite_evidence: strict

- name: auth-flow
  kind: pattern
  triggers: { auth_scheme_detected: true }
  extracts_from: _extracted-codebase.md § Auth + sample login/refresh handlers
  sections: [login_and_refresh, password_reset, password_hashing, mfa_and_passkeys, csrf, forbidden]
  mirror_existing: true
  fallback: ai-patterns/auth-flow.md

- name: zero-trust
  kind: pattern
  triggers: { signal_confirmed_any: [multi-tenant, payment, compliance] }
  extracts_from: _extracted-codebase.md § Auth + § "Cross-cutting concerns"
  sections: [boundaries, example, order_of_work, forbidden]
  fallback: ai-patterns/zero-trust.md

- name: tenant-isolation
  kind: pattern
  triggers: { signal_confirmed: multi-tenant }
  extracts_from: _extracted-codebase.md § "Cross-cutting concerns" § multi-tenant + tenant resolution + query scoping
  sections: [invariant, isolation_layers, review_methodology, detectors]
  mirror_existing: true
  fallback: ai-patterns/tenant-isolation.md

- name: security-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Auth + § "Cross-cutting concerns" + dynamic/feedback-learned.md
  sections: [project_specific_first, must, must_not]
  mirror_existing: true
  fallback: _examples/security-principles.md

- name: security-audit
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md (full)
  sections: [understand, organize, retrieve, generate, update, validate]
  fallback: commands/security-audit.md

- name: secret-scan
  kind: command
  triggers: { always: true }
  fallback: commands/secret-scan.md   # the remediation session; its detection primitive is the secret-scan-method skill below

- name: secret-scan-method
  kind: skill
  triggers: { always: true }
  fallback: skills/secret-scan-method/SKILL.md   # renamed from secret-scan 2026-10-18: a skill and a command sharing a name resolve to the skill (Claude Code skills docs), which hid the /secret-scan session

- name: ssrf-scan
  kind: skill
  triggers: { grep_evidence: "fetch\\(|axios|httpx|requests\\.get|http\\.Get|open-uri|url|webhook|preview|import.*url|avatar|res\\.redirect|sendRedirect|returnUrl|redirect_uri" }
  extracts_from: _extracted-codebase.md § "API surface" (outbound fetch sinks + user-URL inputs)
  fallback: skills/ssrf-scan/SKILL.md

- name: deps-audit
  kind: skill
  triggers: { package_manager_detected: true }
  fallback: skills/deps-audit/SKILL.md

- name: threat-model
  kind: command
  triggers: { always: true }
  fallback: commands/threat-model.md   # the session; its primitive is the threat-model-method skill below

- name: threat-model-method
  kind: skill
  triggers: { always: true }
  fallback: skills/threat-model-method/SKILL.md   # renamed from threat-model 2026-10-18: a skill and a command sharing a name resolve to the skill (Claude Code skills docs), which hid the /threat-model session

- name: dependency-vuln-check
  kind: command
  triggers: { always: true }
  sections: [phase_1_understand, phase_2_organize, phase_3_retrieve, phase_4_generate, phase_6_validate, output_format, what_to_do_next]
  fallback: commands/dependency-vuln-check.md   # the source IS the fallback (per phase-4.2-apply.md step 2): the prior `stub-from-sections` had no `sections:` list, so a no-signal project received an empty skeleton instead of a command

- name: injection-scan
  kind: skill
  triggers: { always: true }   # every app has an interpreter sink; a repo without one reports each class N/A
  fallback: skills/injection-scan/SKILL.md

- name: file-access-scan
  kind: skill
  triggers: { always: true }   # read sinks (sendFile / open / static mounts) exist even where no upload does
  fallback: skills/file-access-scan/SKILL.md

- name: xss-scan
  kind: skill
  triggers: { always: true }   # covers server-rendered HTML and cookie/CSRF config, not only a frontend
  fallback: skills/xss-scan/SKILL.md

- name: data-exposure-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/data-exposure-scan/SKILL.md

- name: logic-race-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/logic-race-scan/SKILL.md

- name: sast-scan
  kind: skill
  triggers: { always: true }
  fallback: skills/sast-scan/SKILL.md

- name: iac-scan
  kind: skill
  triggers: { always: true }   # a repo with no infra files reports every iac class N/A
  fallback: skills/iac-scan/SKILL.md

- name: ci-security-scan
  kind: skill
  triggers: { ci_config_detected: true }   # /security-audit also dispatches it on any whole-repo run holding a CI file
  fallback: skills/ci-security-scan/SKILL.md

- name: mobile-security-scan
  kind: skill
  triggers: { mobile_framework_detected: true }   # /security-audit also runs it on every whole-repo run; no mobile root → one N/A line
  fallback: skills/mobile-security-scan/SKILL.md

- name: llm-trust-scan
  kind: skill
  triggers: { llm_usage_detected: true }   # /security-audit also runs it on every whole-repo run; no model call → one N/A line
  fallback: skills/llm-trust-scan/SKILL.md

- name: mcp-server-scan
  kind: skill
  triggers: { grep_evidence: "@modelcontextprotocol/sdk|from mcp|FastMCP|tools/call|mcpServers" }   # servers, clients and committed client configs (.mcp.json carries mcpServers)
  fallback: skills/mcp-server-scan/SKILL.md

- name: security-fix
  kind: command
  triggers: { always: true }
  fallback: commands/security-fix.md   # the source IS the fallback, as for dependency-vuln-check

- name: security-live-scan
  kind: command
  triggers: { always: true }
  fallback: commands/security-live-scan.md
```
