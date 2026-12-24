---
name: code-quality
description: What clean, safe code means here.
applies-to: every-agent, every-command, every-code-writing-task
severity: must
---

# Rule: Code quality

## Must

- One responsibility per function, clear names, no dead or commented-out code. No "utils" dump without a home in `ai/modules.md`.
- Parameterized queries, indexes, no N+1, paginated lists.
- The project's own error types; null handled.
- Validate input at trust boundaries and re-validate where data crosses one, whatever its type says (precedence A30). Never trust client data.

## Must not

- `any` or unchecked `unknown` without a written reason. Debug prints: use the project logger. Secrets in code or logs.
- A TODO without owner and date: `TODO(@owner YYYY-MM-DD): why` (`THR-TODO`).
- `--no-verify` or a skipped hook without the person's word.
- Unrelated changes in one commit.
- `git add -A`, `-u`, `.` or a directory, or a formatter run beyond your files: another session may share this checkout. Name the paths and check `git diff --cached --name-only` before committing.

## Should

- No comments unless the why is not obvious. The exported/public surface carries a one-line contract docstring where the docs rule asks (precedence A4).
- Local notes, tools and state go in `ops-local/`, gitignored: never `~/Downloads`, temp or a scratchpad. A script used twice moves into the repo.
- A secret the person hands over: they paste it into an empty file there. Check its prefix and length; never print it.
