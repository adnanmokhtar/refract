---
name: secret-scan-method
description: Use when asked to find committed keys, tokens or passwords in code, staged changes or git history, before a push or before a repo goes public. Tells a real secret from a test value; never prints it.
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# secret-scan-method

Finds committed secrets in the working tree, staged changes and history, and says which are real. A secret in an old commit is still leaked.

## Procedure

1. `bash <this skill's base directory>/scripts/secret-scan-method.sh <root>`: working tree, files that hold secrets, `ARG` and `ENV` secrets in images, and the files an agent loads every session (critical there, even in a private repo).
2. `--staged`: before a commit.
3. `--history`: the whole history, on a first audit or before a repo goes public; `--history-days=90` otherwise. `--no-write` when the git folder must not be touched: it also reaches commits no branch holds (after a history rewrite).
4. Read each listed file: a value is a finding; `${VAR}` or a template is not. An `ARG` used only with `RUN --mount=type=secret` is safe.
5. Sort every hit (below), then find when it was added: `git log --all --source -- <file>`.

`--history` hands its report to `scripts/map-history-hits.py`, which gives each hit its commit and path. It needs gitleaks. Missing: say `NOT-RUN (brew install gitleaks)`, never install it, and read by hand. No Bash: read `.env*`, config, deploy, CI, seed, test and doc files for the shapes below, and mark history `blocked (no shell)`. trufflehog, if installed, is a second check: `trufflehog filesystem . --results=verified --json`. Say which engine ran.

## What to look for

| Provider | Shape |
|---|---|
| Anthropic, OpenAI, Gemini, HuggingFace | `sk-ant-`, `sk-`, `AIza` (see below), `hf_` |
| Stripe | `sk_live_`, `rk_live_`, `whsec_` |
| AWS | `AKIA` and 16 characters; `aws_secret_access_key` |
| GitHub, npm | `ghp_`, `github_pat_`, `gho_`, `ghs_`, `ghu_`; `npm_` |
| Slack, SendGrid, Twilio | `xoxb-` and family; `SG.`; `SK` and 32 hex |
| Google service account | `"type":"service_account"` |
| Keys and URLs | `-----BEGIN … PRIVATE KEY-----`; `postgres://user:pass@host` and other database URLs |
| Any | a literal beside `secret`, `token`, `password`, or a token signing key; a **default** used when the variable is missing |

## Reading the output

- **Exit code 1 means leaks or an error.** Only the report tells which. An empty report with a non-zero exit is a failed run.
- A provider rule is a **match**. A generic or entropy rule is **suspicion**: read the line before rating it.
- A tree hit has no commit. That does not mean "not shipped": look it up in the history run.

| Hit | First step | Then |
|---|---|---|
| Provider shape, live | **Rotate at the provider** | check the old value is refused, read the provider's log for the window, then clean history |
| Provider shape, already rotated | prove it is refused | accept with a note |
| Entropy beside `token`, `secret`, `password` | find out what it is | rotate, or allow-list with a reason |
| A hash, long config value, generated test token | nothing | allow-list with a reason |
| Private key | replace the pair, remove the public half everywhere | clean, issue again |

**Rotate before you remove.** Deleting the commit leaves the secret in clones, forks and the platform's events. One that reached an image, bundle or source map needs that artifact pulled too. `/secret-scan` holds the rotation steps and the history clean-up.

## False positives / gotchas

- **Firebase `AIza…`** in `google-services.json`, `GoogleService-Info.plist` or a web config is an id, not a secret. A **Gemini** key with the same shape is critical. `pk_live_` is public.
- Fake test keys: allow-list them **by path, for the generic rule only**, so a real key in a test still fires (gitleaks 8.25 and later):
  ```toml
  [extend]
  useDefault = true
  [[allowlists]]
  description = "Synthetic credentials in tests. Generic rule only."
  targetRules = ["generic-api-key"]
  paths = ['''(^|/)(test|tests|__tests__|e2e|mocks|fixtures)/''', '''\.(spec|test|mock)\.[cm]?[jt]sx?$''']
  ```
- A `.gitleaksignore` line is tied to one commit and line: it does not cover a tree scan or a moved line. Never switch a rule off to quiet a path.

## Halt conditions

- Every finding has the commit (or `working tree`), `path:line`, rule id and a **redacted** excerpt. A report that shows the secret is a second leak.
- No clean-up steps that skip rotation.
- Entropy hits are listed apart from provider matches.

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
