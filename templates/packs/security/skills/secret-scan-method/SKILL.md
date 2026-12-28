---
name: secret-scan-method
description: "Finds committed keys, tokens and passwords in code, staged changes or git history, before a push or before a repo goes public. Tells a real secret from a test value and never prints it. Rotation and clean-up are /secret-scan."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# secret-scan-method

Finds committed secrets and says which are real. A secret in an old commit is still leaked.

1. `bash <this skill's base directory>/scripts/secret-scan-method.sh <root>`: working tree, files that hold secrets, `ARG` and `ENV` in images, and the files an agent loads every session (critical there, even in a private repo).
2. `--staged` before a commit. `--history` for the whole history, on a first audit or before a repo goes public; `--history-days=90` otherwise. `--no-write` when the git folder must not be touched: it also reaches commits no branch holds.
3. Read each listed file: a value is a finding; `${VAR}` or a template is not. An `ARG` used only with `RUN --mount=type=secret` is safe. A **default** used when the variable is missing counts.

`--history` hands its report to `scripts/map-history-hits.py`, which gives each hit its commit and path. It needs gitleaks. Missing: say `NOT-RUN (brew install gitleaks)`, never install it, and read by hand. No Bash: read `.env*`, config, deploy, CI, seed, test and doc files, and mark history `blocked (no shell)`. A second check, when installed: `trufflehog filesystem . --results=verified --json`. Say which engine ran.

## Reading the output

- **Exit code 1 means leaks or an error.** Only the report tells which. An empty report with a non-zero exit is a failed run.
- A provider rule is a **match**. A generic or entropy rule is **suspicion**: find out what the value is before rating it, and list these apart.
- A tree hit has no commit. That does not mean "not shipped": look it up in the history run.
- **`AIza…`** in `google-services.json`, `GoogleService-Info.plist` or a Firebase web config is an id; a **Gemini** key of the same shape is critical. `pk_live_` is public.
- Fake test keys: allow-list them **by path, for the generic rule only**, so a real key in a test still fires (gitleaks 8.25 and later): `[[allowlists]]` with `targetRules = ["generic-api-key"]` and `paths`, under `[extend] useDefault = true`. A `.gitleaksignore` line is tied to one commit and line. Never switch a rule off to quiet a path.

**Rotate before you remove.** Deleting the commit leaves the secret in clones, forks and the platform's events; an image, bundle or source map that carried it is pulled too.

## Halt conditions

- Every finding has the commit (or `working tree`), `path:line`, rule id and a **redacted** excerpt. A report that shows the secret is a second leak.
- No clean-up steps that skip rotation.

## Output

```
Secret scan — whole history · gitleaks 8.30.1 · no second engine
BLOCKERS (1):
  commit abc1234  src/config/stripe.ts:8   rule:stripe-access-token  match:sk_live_[redacted]
    Action: rotate first, read the API log for the window, then clean history.
WARNINGS (1):
  src/seed.ts:42 (working tree)   rule:generic-api-key  match:9f3a…[redacted]   not classified yet
Next: BLOCKERS → /secret-scan
```
