# Provider facts, by the model that answers

Read on 2026-12-23 from each provider's own pages. **These change with every model.** Before you write a finding that rests on one, open the provider's page for the exact model id the
project configures, and cite it with the date. Behind a gateway, the rules of the model the deployed value names apply. No value in the repository: the finding is unconfirmed, and the check is to read it.

| | "This is not a full answer" | Schema that binds | Usage on a stream |
|---|---|---|---|
| **OpenAI Chat Completions** | `finish_reason` `length`, `content_filter`; `message.refusal` | `response_format: json_schema` with `strict: true`; `strict: true` on a function | only with `stream_options.include_usage`, in the last chunk |
| **OpenAI Responses** | `status: "incomplete"` with `incomplete_details.reason`; a `refusal` content part | `text.format` json_schema strict | in the `response.completed` event |
| **Anthropic Messages** | `stop_reason` `max_tokens`, `refusal`, `model_context_window_exceeded`, `pause_turn` (resume it), `schema_enforcement_failed` (discard, run no tool) | `output_config.format`; `strict: true` on a tool | `message_delta` usage is cumulative: keep the last, never add |
| **Google Gemini** | `finishReason` other than `STOP`; `promptFeedback.blockReason` with no candidate | `responseSchema` with a JSON mime type | `usageMetadata` in the last chunk |
| **Vercel AI SDK** | `finishReason` `length`, `content-filter`, `error` | the object or output helpers with a schema | `totalUsage` when the stream finishes |
| **LangChain** | the wrapped provider's reason in `response_metadata` | `with_structured_output` | `usage_metadata`, summed by the framework |
| **vLLM, Ollama, others** | `finish_reason` when the API copies OpenAI's | the server's grammar option; else the check in code is the only guard | server's own field; often absent |

## Parameters a model refuses with a 400

**Anthropic**
- `temperature`, `top_p`, `top_k`: refused on every model under API version `2026-10-21`; under earlier versions a non-default value is refused on Claude 4.7 and later. So on those models "temperature is not 0" is never a fault; setting it is.
- `thinking: {type: "enabled", budget_tokens}`: refused on Opus 4.7 and later, Sonnet 5 and later, Haiku 5.5, Fable and Mythos 5. They take adaptive thinking.
- `thinking: {type: "disabled"}`: refused on Opus 5.5 and 5.6, Sonnet 5.5 and 5.6, Fable and Mythos 5; on Opus 5 and Haiku 5.5 only at effort `xhigh` or `max`.
- Forced `tool_choice` (`any` or a named tool): refused on Opus 5.5 and 5.6, Sonnet 5.5 and 5.6, Fable and Mythos 5.1 and 5.2. Use `auto` with a strict tool, or structured output.
- An assistant message as the last one sent (prefill): refused on Claude 4.6 and later.

**OpenAI:** reasoning models refuse `max_tokens` (they take `max_completion_tokens`) and most sampling values; the Responses API takes `max_output_tokens`. That cap also counts the hidden reasoning, so a small one returns an empty answer.

**Every SDK:** a large output cap without streaming can be refused before it is sent. A model family that a framework version does not know may get the old parameters: read the framework's release for that id.

## Prompt cache minimum

A shorter prefix is not stored, and no error says so. Anthropic: 512 to 4,096 tokens by model, and not in order of age. OpenAI: 1,024. The proof is the cache-read count in the response, never the marker in the code.
