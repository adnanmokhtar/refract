---
description: "Use when asked to show, follow or filter the logs of the local server, or to find what a failed request logged. Development only."
allowed-tools: [Read, Grep, Glob, Bash, Skill]
---

# /log-tail [error | correlation:<id> | module:<name> | tenant:<id>] [--since=<time>]

Run the `log-tail-method` skill with this filter and give its report. It finds the log, checks how levels and ids are written, filters, groups repeats with their counts, and explains an empty result.

- Production logs: refuse, and point to the central log tool.
- Read the whole window, not the first match. One error seen once and one seen 47 times are different news.
- A cause found: `/fix-bug`, with the lines and ids. A tenant seen where it should not be: `/security-audit`.
