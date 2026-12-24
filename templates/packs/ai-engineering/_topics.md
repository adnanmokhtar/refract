# AI engineering pack: topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

Every `fallback:` is the source file itself, copied whole when the repo gives no signal. `prompt-audit`, `eval-run`, `retrieval-eval` and `vector-index-audit`
need `llm-gateway-audit` beside them: it holds the call inventory (`llm-sites.py`) and the shared script `ai-lib.sh`.

```yaml
- name: ai-feature-reviewer
  kind: agent
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (prompt sites + provider client + retrieval + eval harness + agent loops)
  sections: [persona, contract, how_to_work, dimensions, blocker, never, output_format]
  fallback: agents/ai-feature-reviewer.md
  cite_evidence: strict

- name: rag-architect
  kind: agent
  triggers: { grep_evidence: "\\b(?:pgvector|pinecone|weaviate|qdrant|chromadb|milvus|lancedb|faiss|PGVector|VectorStoreIndex|as_retriever|similarity_search|embeddings\\.create|embedMany|embed_documents|rerank\\w*)\\b|vector_(?:l2|ip|cosine)_ops|USING (?:hnsw|ivfflat)" }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (corpus + chunker + embedding model + vector store + retriever)
  sections: [persona, contract, questions_in_order, not_done_when, output_format]
  fallback: agents/rag-architect.md
  cite_evidence: strict

- name: agent-loop-architect
  kind: agent
  triggers: { grep_evidence: "\\b(?:tool_calls|tool_choice|toolChoice|tool_use|function_call|bind_tools|create_react_agent|create_agent|AgentExecutor|ToolLoopAgent|StateGraph|stopWhen)\\b|@tool\\b|Runner\\.run" }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (tools + agent loop)
  sections: [persona, contract, questions_in_order, audit_mode, not_done_when, output_format]
  fallback: agents/agent-loop-architect.md
  cite_evidence: strict

- name: eval-run
  kind: skill
  triggers: { llm_usage_detected: true }
  fallback: skills/eval-run/SKILL.md

- name: prompt-audit
  kind: skill
  triggers: { llm_usage_detected: true }
  fallback: skills/prompt-audit/SKILL.md

- name: llm-gateway-audit
  kind: skill
  triggers: { llm_usage_detected: true }
  fallback: skills/llm-gateway-audit/SKILL.md

- name: retrieval-eval
  kind: skill
  triggers: { grep_evidence: "\\b(?:pgvector|pinecone|weaviate|qdrant|chromadb|milvus|lancedb|faiss|PGVector|VectorStoreIndex|as_retriever|similarity_search|embeddings\\.create|embedMany|embed_documents|rerank\\w*)\\b|vector_(?:l2|ip|cosine)_ops|USING (?:hnsw|ivfflat)" }
  fallback: skills/retrieval-eval/SKILL.md

- name: vector-index-audit
  kind: skill
  triggers: { grep_evidence: "\\b(?:hnsw|ivfflat|ef_search|ef_construction|hnsw_ef|nprobe|faiss|pgvector|pinecone|weaviate|qdrant|milvus|knn_vector|dense_vector)\\b|vector_(?:l2|ip|cosine)_ops" }
  fallback: skills/vector-index-audit/SKILL.md

- name: add-ai-feature
  kind: command
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" + sibling LLM features
  sections: [build, from_audit]
  fallback: commands/add-ai-feature.md

- name: ai-audit
  kind: command
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (full surface) + existing eval harness
  sections: [read_it_all, questions, severity, answer]
  fallback: commands/ai-audit.md

- name: add-eval-set
  kind: command
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (existing eval harness if any) + § Tests (the project's runner)
  sections: [steps, output_format]
  fallback: commands/add-eval-set.md

- name: evals
  kind: pattern
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (existing eval harness if any)
  sections: [the_set, scorers, the_gate, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/evals.md

- name: rag-pipeline
  kind: pattern
  triggers: { grep_evidence: "\\b(?:pgvector|pinecone|weaviate|qdrant|chromadb|milvus|lancedb|faiss|PGVector|VectorStoreIndex|as_retriever|similarity_search|embeddings\\.create|embedMany|embed_documents|rerank\\w*)\\b|vector_(?:l2|ip|cosine)_ops|USING (?:hnsw|ivfflat)" }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (embedding model + vector store + retrieval)
  sections: [steps, measure_each_step, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/rag-pipeline.md

- name: vector-store-ops
  kind: pattern
  triggers: { grep_evidence: "\\b(?:hnsw|ivfflat|ef_search|ef_construction|hnsw_ef|nprobe|faiss|pgvector|pinecone|weaviate|qdrant|milvus|knn_vector|dense_vector)\\b|vector_(?:l2|ip|cosine)_ops" }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (vector store + index type + ANN params + refresh path)
  sections: [which_index, keep_it_right, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/vector-store-ops.md

- name: fine-tuning
  kind: pattern
  triggers: { grep_evidence: "fine.?tun(e|ed|ing)|\\b(q?lora|peft|axolotl|unsloth)\\b|training.?data|\\.jsonl" }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (any fine-tune / training pipeline + dataset + eval)
  sections: [ladder, where, data, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/fine-tuning.md

- name: prompt-engineering
  kind: pattern
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (prompt assembly + output parsing)
  sections: [shape, parameters_and_models, version, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/prompt-engineering.md

- name: agent-design
  kind: pattern
  triggers: { grep_evidence: "\\b(?:tool_calls|tool_choice|toolChoice|tool_use|function_call|bind_tools|create_react_agent|create_agent|AgentExecutor|ToolLoopAgent|StateGraph|stopWhen)\\b|@tool\\b|Runner\\.run" }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (tools + agent loop)
  sections: [lowest_rung, loop, tools, when_a_person_decides, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/agent-design.md

- name: llm-gateway
  kind: pattern
  triggers: { llm_usage_detected: true }
  extracts_from: _extracted-codebase.md § "AI/LLM integration" (provider client + routing + caching)
  sections: [what_it_owns, caches, what_goes_wrong]
  mirror_existing: true
  fallback: ai-patterns/llm-gateway.md

- name: ai-engineering-principles
  kind: rule
  triggers: { llm_usage_detected: true }
  sections: [must]
  mirror_existing: true
  fallback: rules/ai-engineering-principles.md
```
