---
description: "Shows, follows or filters the local server's log, or finds what a failed request logged. Development only."
allowed-tools: [Read, Grep, Glob, Bash, Skill]
---

# /log-tail [error | correlation:<id> | module:<name> | tenant:<id>] [--since=<time>]

Run the `log-tail-method` skill with this filter over the whole window, not the first match, and give its report.

- Production logs: refuse, and point to the central log tool.
- A cause found: `/fix-bug`, with the lines and ids. A tenant seen where it should not be: `/security-audit`.
