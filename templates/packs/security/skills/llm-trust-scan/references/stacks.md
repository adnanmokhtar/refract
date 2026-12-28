# llm-trust-scan: where each stack keeps things

- **Vercel AI SDK:** `experimental_telemetry` records inputs and outputs unless told not to; `needsApproval` on a `tool(…)`.
- **OpenAI SDK, Agents SDK:** `needsApproval`, `tool_use_behavior`; Responses `store`; provider vector stores.
- **LangChain, LangGraph:** `interrupt()` is the approval; `as_retriever(search_kwargs=…)`, `set_llm_cache(`, LangSmith env variables.
- **Tenant filter by store:** pgvector `<=> <-> <#>` in SQL, Pinecone `namespace=`, Qdrant `query_filter`, Weaviate `.with_tenant(`, Chroma `where=`, LlamaIndex `MetadataFilters`.
- **Raw HTTP or a gateway:** a `tools` array and a dispatcher switch, the app's own markdown component and logger.
- Prompt modules often hold no model call, and a tool is declared in one file and run in another: read both.
- Absence prints nothing: an effect tool with no approval, a vector query with no tenant, a register that omits the provider.
- `llm-sites.py` (ai-engineering pack) lists the call sites. Without it the script uses its own file list and says so.
- Semgrep `ai/`, CodeQL, promptfoo, garak and PyRIT are `NOT-RUN` unless the user names them. They support a row; they never decide one.

**Large platforms.** One unit is a prompt, its tools and its renderer. Order units by power: write, spend, send or run first, then other tenants' data. Read the top 30 whole. List the rest as `Live, unreviewed (k units)`, never `checked`.
