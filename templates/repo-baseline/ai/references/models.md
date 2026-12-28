# Models reference — which tools route to which models

`ai/` is **model-agnostic and tool-agnostic**: every tool set up here reads the same knowledge. Anything for one model ("use Sonnet for this") goes in agent frontmatter under `.claude/`, never in `ai/`.

## Universal rule: AGENTS.md is the cross-tool anchor

`AGENTS.md` at the repo root is consumed by at least 8 tools (Codex, Cursor, Aider, Amp, Cline, Copilot, Windsurf, OpenCode). Tool-specific files (`.cursor/rules/`, `.clinerules/`, ...) refine it, never contradict it.

Claude Code reads `CLAUDE.md` (superset of `AGENTS.md`) + `.claude/` for agents/skills/hooks/commands.
Gemini CLI reads `GEMINI.md`.

---

## Driver matrix — tool → default model(s)

| Driver | Default provider | Switchable to | Switching mechanism |
|---|---|---|---|
| Claude Code | Anthropic Claude (Opus, Sonnet, Haiku) | Any Anthropic-compatible endpoint (Kimi K2, self-hosted) | `ANTHROPIC_BASE_URL` + `ANTHROPIC_AUTH_TOKEN` env vars |
| OpenCode | User-configured (supports many) | Any OpenAI-compatible or Anthropic-compatible | `opencode.json` `provider` block |
| Cursor | Cursor-hosted (GPT + Claude + Gemini) | Bring-your-own-key for Anthropic / OpenAI / Google | Settings > Models |
| Aider | OpenAI / Anthropic / others (CLI picks) | Any LiteLLM-supported (incl. Kimi, Qwen, DeepSeek, Ollama) | `--model`, `--openai-api-base`, `OPENAI_API_BASE` env |
| Continue.dev | User-configured per model | Any OpenAI-compatible or Anthropic | `.continue/config.yaml` `models:` list |
| Cline / Roo | User-configured per request | Any OpenAI-compatible, Anthropic, Gemini, local | VS Code settings > Cline > API Provider |
| Windsurf | Cascade (Codeium-hosted) | Hosted models (Sonnet, GPT, o1, Qwen3 Coder) | Cascade UI model picker |
| GitHub Copilot | GitHub-hosted (GPT + Claude + Gemini) | Pick from Copilot's supported set | VS Code `github.copilot.chat.model` |
| Codex CLI | OpenAI (GPT-5 series) | Via OpenAI endpoint proxy | `~/.codex/config.toml` |
| Gemini CLI | Google Gemini | Gemini Pro / Flash variants | `--model`, `GEMINI_MODEL` env |

---

## Model routing recipes (common setups)

### Claude Code → Kimi K2 (Moonshot)
Kimi exposes Anthropic-compatible endpoints. Swap the base URL:

```bash
export ANTHROPIC_BASE_URL=https://api.moonshot.ai/anthropic
export ANTHROPIC_AUTH_TOKEN=sk-moonshot-...
claude
```

### Claude Code → local LLM (via LiteLLM or Ollama proxy)
Use a local Anthropic-compat proxy (`claude-code-proxy` or LiteLLM in Anthropic mode):

```bash
export ANTHROPIC_BASE_URL=http://localhost:4000
export ANTHROPIC_AUTH_TOKEN=dummy
claude
```

### Aider → Kimi K2
Kimi K2 via Moonshot's OpenAI-compatible endpoint:

```bash
export OPENAI_API_BASE=https://api.moonshot.ai/v1
export OPENAI_API_KEY=sk-moonshot-...
aider --model openai/kimi-k2-turbo-preview
```

### Aider → DeepSeek V3
```bash
aider --model deepseek/deepseek-chat --api-key deepseek=sk-...
```

### Continue.dev → multi-model list
`.continue/config.yaml`:
```yaml
models:
  - name: Claude Sonnet
    provider: anthropic
    model: claude-sonnet-5-6
  - name: Kimi K2
    provider: openai
    model: kimi-k2-turbo-preview
    apiBase: https://api.moonshot.ai/v1
  - name: Local Qwen
    provider: ollama
    model: qwen2.5-coder:32b
```

### OpenCode → any provider
`opencode.json` (keys come from the environment, never from this committed file):
```json
{
  "provider": {
    "anthropic": { "options": { "apiKey": "{env:ANTHROPIC_API_KEY}" } },
    "moonshot": {
      "npm": "@ai-sdk/openai-compatible",
      "options": { "apiKey": "{env:MOONSHOT_API_KEY}", "baseURL": "https://api.moonshot.ai/v1" },
      "models": { "kimi-k2-turbo-preview": {} }
    }
  },
  "model": "anthropic/claude-sonnet-5-6"
}
```

### Cline → custom endpoint (Kimi, local, Groq, etc.)
VS Code settings > Cline > API Provider: "OpenAI Compatible" → base URL + key.

---

## Picking a driver

Claude Code, where `.claude/` is populated: another driver loses its agents, skills and hooks (`tool-parity.md` says which). Otherwise any driver that reads `AGENTS.md`.

---

## Local model support (Ollama, llama.cpp, vLLM)

| Local stack | OpenAI-compat endpoint |
|---|---|
| Ollama | `http://localhost:11434/v1` |
| llama.cpp server | `http://localhost:8080/v1` |
| vLLM | `http://localhost:8000/v1` |
| LM Studio | `http://localhost:1234/v1` |

Drivers: Aider, Continue, Cline, OpenCode all support local out of the box. Claude Code needs an Anthropic-compat proxy in front of the local model.
