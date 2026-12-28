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

`/setup-project --minimal` copies the files above; standard mode copies the whole pack.

- No skill on day one: all five need model calls to read, and four of them need `llm-gateway-audit` beside them for the inventory.
- `evals`, since nothing ships without one, and `llm-gateway`, which `add-ai-feature` builds first. Everything else installs on its signal.
