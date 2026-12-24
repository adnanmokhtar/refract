---
track: ai-engineering
purpose: "Building LLM/AI features well: RAG, evals, prompts, agents, and the LLM gateway."
essentials:
  agents: [ai-feature-reviewer]
  commands: [add-ai-feature]
  skills: []
  rules: [ai-engineering-principles]
  ai-patterns: [evals, llm-gateway]
---

# AI engineering: the minimal set

Copied by `/setup-project --minimal`; standard mode copies the whole pack.

- **Agent:** `ai-feature-reviewer` judges any LLM feature. The two architects install when the repo shows retrieval or tool calls.
- **Command:** `add-ai-feature` builds one. `/ai-audit` and `/add-eval-set` work on features that already exist.
- **Skills:** none on day one. All five need model calls to read; four of them need `llm-gateway-audit` beside them for the inventory.
- **Rule:** AI-1 to AI-9, on one page.
- **Patterns:** `evals`, since nothing ships without one, and `llm-gateway`, which `add-ai-feature` builds first. The others install on their signals.
