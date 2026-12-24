---
description: "Use when asked to try, call or check a route on the running local server: sends the requests and compares status and body with what the code declares."
allowed-tools: [Read, Grep, Glob, Bash, Task, Skill]
---

# /endpoint-test [METHOD /path | controller]

1. **Which route?** `METHOD /path` as given. A controller name: list its routes and ask. Nothing: the routes in the current diff.
2. **Which server?** Address and port from the project's own files (`CLAUDE.md`, README, compose, `.env.example`). Local only, or a tunnel the user named in this session. Never production credentials. Not running: start it where the project's own page says you may, else ask the user to.
3. Hand the route to `@endpoint-tester`, which picks the cases and runs them with the `endpoint-test-method` skill. Not installed: run that skill yourself.
4. Report what came over the wire: the status line, the body, the header. "Expected shape" and "looks correct" are not results.

| Seen | Next |
|---|---|
| another tenant's row came back | stop: blocker, `/security-audit` |
| a repeated key made a second row | `/fix-bug` |
| 500 with no body | `/log-tail correlation:<id>`, then `/fix-bug` |
| right status, wrong body | `/fix-bug`: a 200 is not a pass |
| an edit does not show | restart the server and run again |

Output: `## /endpoint-test: <METHOD path>: PASS | FAIL | LEAK`, the table of cases, the `curl` commands to repeat them, and what is still open.
