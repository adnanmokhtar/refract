# AI engineering pack: stack

Works with any model behind an API: Anthropic, OpenAI, Google, a cloud's hosted models, or open weights behind vLLM, Ollama or a proxy. The code is found by its calls (SDK, framework or plain HTTP), not by the provider's name.

It expects, and says so when one is missing:

- **a gateway:** one module all model calls go through;
- **a schema mode** for output that code reads;
- **an embedding model and a vector store**, only when the product retrieves;
- **an eval harness** that CI can fail on;
- **a price table and usage rows** when users are billed.

Examples are TypeScript. The project's own names come from `_extracted-codebase.md` § AI/LLM integration.

**What goes stale:** model ids and shutdown dates (`skills/llm-gateway-audit/scripts/model-lifecycle.tsv`) and which model refuses which parameter (`skills/prompt-audit/references/providers.md`). Both carry the date they were read. The table reports itself `STALE` after 90 days; refresh it from the pages it names.

**Who owns what.** This pack asks whether the feature is right, measured and paid for. The **security** pack asks whether it can be turned: injection, output used as code, tool rights, whose documents are found, secrets in prompts. **finops** owns the bill, **observability** the pipeline for logs and metrics. When an owner is not installed, the site is listed and tagged, never graded here.
