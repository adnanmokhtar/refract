# mcp-server-scan: what to read per stack

| Stack | Server | Auth and session options | Client |
|---|---|---|---|
| TypeScript SDK | `McpServer`, `registerTool(`, `StreamableHTTPServerTransport`, `SSEServerTransport`, `StdioServerTransport` | `sessionIdGenerator`, `enableDnsRebindingProtection`, `allowedHosts`, `allowedOrigins` (names change by version), `requireBearerAuth`, `authInfo` on `extra` | `StreamableHTTPClientTransport`, `OAuthClientProvider`, `redirectToAuthorization` |
| Python SDK, FastMCP | `FastMCP(…)`, `@mcp.tool()`, `mcp.run(transport=…)` | `host=`, `port=`, the token verifier | `ClientSession`, `streamablehttp_client` |
| Hand-written JSON-RPC | a route that switches on `'initialize'`, `'tools/list'`, `'tools/call'` | the route's guards, the token store, the session map | |
| Client configs | | | `.mcp.json`, `.cursor/mcp.json`, `.vscode/mcp.json`, `claude_desktop_config.json`: `command`, `args`, `env`, `url` |

Known cases: MCP Inspector before 0.14.1 (CVE-2025-49596), mcp-remote (CVE-2025-6514).

**Many servers.** Rank by transport (HTTP before stdio), audience (remote and multi-tenant first) and tools (write before read). Read the top 10 whole; list the rest as `Live, unreviewed (k servers)`.
