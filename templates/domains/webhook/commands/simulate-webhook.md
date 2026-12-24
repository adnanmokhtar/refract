---
description: "Use when asked to test, check or debug a webhook: webhook replay, a forged or changed message, duplicates, or events that arrive and do nothing. Reads the receiving path, then posts signed fixtures to the local server and shows the answer and the rows that changed."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /simulate-webhook [<fixture>] [--tamper] [-u <non-production url>]

Posts what the provider would post, and shows what the system did.

## Stop if any of these fails

- The target is `localhost`, `127.0.0.1`, or a host the person named as development or staging. Never production.
- The secret is the development one, from the environment, never printed.
- The fixture holds no real person, number or token.

## 1. Read the path first

Read whole: route and body handling, signature check, event table and its unique key, job and handlers, sweep, tenant look-up, comparison job, and the provider's current page on signing. Put `.claude/lenses/webhook-review.md` to them. Report every fault you see, even if the run passes. Look for other routes that take outside messages with no check.

## 2. Prepare

Fixtures: `test/fixtures/<provider>/<name>.json` (for example `test/fixtures/whatsapp/text-message.json`), full bodies as the provider sends them. None there: use the provider's own tool (`stripe trigger`, `gh webhook forward`, a resend from its page) or its documented example with ids replaced. The account in it must exist in the local seed; if not, say how to seed it.

Sign with the provider's scheme and the **current** time, over the exact bytes you send:

```bash
F=test/fixtures/whatsapp/text-message.json; URL="http://localhost:<port>/<webhook route>"
SIG=$(openssl dgst -sha256 -hmac "$WEBHOOK_SECRET" < "$F" | sed 's/^.* //')
curl -s -w '\n%{http_code} %{time_total}s\n' -X POST "$URL" \
  -H 'Content-Type: application/json' -H "X-Hub-Signature-256: sha256=$SIG" --data-binary @"$F"
```

`-d @file` removes line ends and breaks the signature. Use `--data-binary`.

## 3. Run

Read the rows before and after each, and wait for the job.

| Case | Expected |
|---|---|
| good message | 2xx, fast; one event row; the effect once |
| the same again; then ten at once | 2xx; nothing new |
| `--tamper`: change one byte **after** signing | 401, no row |
| no signature; a short one; the wrong secret | 401, not 500 |
| right signature, old time (if the scheme has one) | refused |
| unknown type | 2xx, stored, no crash |
| unknown account | 2xx, stored, alert |
| a batch with one bad event | the others done |
| two events in the wrong order | right final state |
| a later state under the same id | processed, not taken for a duplicate |
| handler throws once | tried again, done once |
| not JSON; far too large | 4xx, server still up |

Without a flag run all that fit. With a fixture name, that one and its duplicate.

## Report

```
## /simulate-webhook: <PASS | FAIL | INCOMPLETE>   provider=<…>   target=<url>
<case>  <fixture>  HTTP <status> <ms>  event row=<id, status | none>  effect=<rows before → after | none>  → <OK | FAULT>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <what a stranger can do, or what is lost or doubled>. Fix: <…>
Not run: <case> · <why>
## What to do next
```

Only answers and rows you read. A 200 alone proves nothing: show the effect. Every fault has its own line, those found by reading too, worst first. Remove the rows you made, or say where they are.
