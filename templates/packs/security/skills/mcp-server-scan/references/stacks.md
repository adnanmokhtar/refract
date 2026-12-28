# mcp-server-scan: what to read per stack

- **TypeScript SDK.** `sessionIdGenerator`, `enableDnsRebindingProtection`, `allowedHosts`, `allowedOrigins` (names change by version), `requireBearerAuth`, `authInfo` on `extra`. Client: `OAuthClientProvider`, `redirectToAuthorization`.
- **Python SDK, FastMCP.** `host=`, `port=`, `transport=` on `mcp.run`, the token verifier.
- **Hand-written JSON-RPC.** The route that switches on `'initialize'`, `'tools/list'`, `'tools/call'`: its guards, the token store, the session map.
- **Client configs.** `.mcp.json`, `.cursor/mcp.json`, `.vscode/mcp.json`, `claude_desktop_config.json`: `command`, `args`, `env`, `url`.

Known cases: MCP Inspector before 0.14.1 (CVE-2025-49596), mcp-remote (CVE-2025-6514).

**Many servers.** Rank by transport (HTTP before stdio), audience (remote and multi-tenant first) and tools (write before read). Read the top 10 whole; list the rest as `Live, unreviewed (k servers)`.
