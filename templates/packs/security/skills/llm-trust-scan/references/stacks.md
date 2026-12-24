# llm-trust-scan: where each stack keeps things

| Stack | Prompt | Tools and approval | Renderer, tracing, retrieval |
|---|---|---|---|
| Raw HTTP or a gateway | `messages: [{ role: 'system' … }]` in a use case | a `tools` array and a dispatcher switch | the app's own markdown component, its logger, SQL with `<=>` |
| OpenAI SDK, Agents SDK | `instructions=`, `input=`, `messages=` | `function_tool`, `needsApproval`, `tool_use_behavior` | Responses `store`, provider vector stores |
| Anthropic SDK | `system=`, `messages=` | `tools=[…]`, `tool_result`, `tool_runner` | |
| Vercel AI SDK | `system:`, `prompt:` | `tool({ inputSchema, execute })`, `needsApproval` | `experimental_telemetry` records inputs and outputs unless told not to |
| LangChain, LangGraph | `SystemMessage(`, `from_messages([("system", …)])` | `@tool`, `ToolNode`, `interrupt()` | `as_retriever(search_kwargs=…)`, `set_llm_cache(`, LangSmith env |
| LlamaIndex | `system_prompt=` | `FunctionTool` | `MetadataFilters` |
| Vector stores | | | pgvector `<=> <-> <#>`, Pinecone `namespace=`, Qdrant `query_filter`, Weaviate `.with_tenant(`, Chroma `where=` |

- Prompt modules often hold no model call, and a tool is declared in one file and run in another: read both.
- Absence prints nothing: an effect tool with no approval, a vector query with no tenant, a register that omits the provider.
- `llm-sites.py` (ai-engineering pack) lists the call sites. Without it the script uses its own file list and says so.
- Semgrep `ai/`, CodeQL, promptfoo, garak and PyRIT are `NOT-RUN` unless the user names them. They support a row; they never decide one.

**Large platforms.** One unit is a prompt, its tools and its renderer. Order units by power: write, spend, send or run first, then other tenants' data. Read the top 30 whole. List the rest as `Live, unreviewed (k units)`, never `checked`.
