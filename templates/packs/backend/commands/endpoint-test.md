---
description: "Calls one route on the running local server and compares status and body with what the code declares: try this endpoint, does this route work. Not for finding the cause (/fix-bug)."
allowed-tools: [Read, Grep, Glob, Bash, Task, Skill]
---

# /endpoint-test [METHOD /path | controller]

1. **Which route?** A controller name: list its routes and ask. Nothing: the routes in the current diff.
2. **Which server?** Address and port from the project's own files (`CLAUDE.md`, README, compose, `.env.example`). Local only, or a tunnel the user named in this session. Never production credentials. Not running: start it where the project's own page says you may, else ask the user to.
3. Hand the route to `@endpoint-tester`; not installed: run the `endpoint-test-method` skill yourself.
4. Report what came over the wire: the status line, the body, the header. "Looks correct" is not a result.

Another tenant's row came back: stop, blocker, `/security-audit`. A repeated key made a second row, or a right status with a wrong body: `/fix-bug`. A 500 with no body: `/log-tail correlation:<id>`, then `/fix-bug`. An edit does not show: restart the server and run again.

Output: `## /endpoint-test: <METHOD path>: PASS | FAIL | LEAK`, the table of cases, the `curl` commands to repeat them, and what is still open.
