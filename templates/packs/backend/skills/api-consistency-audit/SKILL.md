---
name: api-consistency-audit
description: "Use when asked whether an API is consistent, or why its endpoints disagree on response shape, errors, field or path naming, paging, headers, logs or metrics. Finds the outliers against the project's own convention. Read-only; /polish fixes them."
kind: skill
pack: backend
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: api-consistency-audit

Finds endpoints that differ from their siblings. One shape used everywhere is never drift, whichever it is; only the mix is. `/polish` on a `backend-*` project runs it and applies the fixes; run it alone for a report.

## Run

1. **Find the convention**: `ai/api-conventions.md`, else `_extracted-idioms.md § API conventions` (measured, so unconfirmed until the person agrees: report, rename nothing). Neither, or an axis marked `split`: under `/polish` return the shapes you count; alone, stop on that axis. The project's choice beats the textbook: a surface that is all singular is right, and the plural newcomer is the outlier.
2. **List the routes**: `METHOD /path  file:line`, one a line, from the controllers or the framework's route command (`references/<framework>.md`). Find the shared envelope, error handler, limiter and list helper.
3. With a shell: `bash <this skill's folder>/scripts/api-consistency-probes.sh --routes=<file> <server roots>` for paths (§3b), timeouts (§12) and retries (§13). Without one, read the routes and clients.
4. **For each row below, group the endpoints by what they do.** Report those outside the largest group, each with the sibling it contradicts. Honour written exemptions.

## The 22 fingerprints

Sixteen are drift and carry a `closure_verb`; six are a missing ability and carry `routed_to` in its place.

| § | subclass | What to compare | closure_verb |
|---|---|---|---|
| 1 | response-envelope-drift | the top level of success bodies | `unify-envelope` |
| 2 | error-contract-drift | the keys and content type of 4xx and 5xx; a raw stack or framework page | `unify-error-contract` |
| 3 | naming-convention-drift | the case of request and response fields | `unify-naming` |
| 3b | resource-naming-drift | paths: number, case, verbs, depth, a repeated or empty segment | `unify-naming` |
| 4 | pagination-drift | cursor, page, offset or after/before | `unify-pagination` |
| 5 | versioning-drift | `/v1` and `/v2` doing the same work with no deprecation | `unify-versioning` |
| 6 | auth-header-drift | bearer, API key, custom header | `unify-auth-header` |
| 7 | idempotency-key-missing | writes that need the key by convention and do not take it | `add-idempotency-key` |
| 8 | rate-limit-header-drift | the quota header family | `unify-rate-limit-headers` |
| 9 | log-field-drift | one idea, several field names (`userId`, `user_id`) | `unify-log-fields` |
| 10 | metric-name-drift | names and unit suffixes | `unify-metric-names` |
| 11 | trace-span-drift | span names and attributes | `unify-trace-spans` |
| 12 | timeout-policy-drift | values for the same kind of call | `unify-timeout-policy` |
| 13 | retry-policy-drift | count, backoff, jitter for the same kind of call | `unify-retry-policy` |
| 14 | openapi-coverage-gap | routes missing from the spec | `add-openapi-doc` |
| 15 | example-coverage-gap | spec operations with no real example | `add-endpoint-example` |

| § | subclass | What to look for | routed_to |
|---|---|---|---|
| 8b | rate-limit-enforcement-missing | a write or costly read with no limiter, even when no sibling has one | `/add-endpoint` step 6 + `ai/patterns/rate-limiting.md` |
| 8c | etag-conditional-drift | reads with no `ETag` beside ones that have it; an `ETag` that never gives 304 | `ai/patterns/conditional-requests.md` |
| 8d | optimistic-concurrency-missing | a versioned record written with no `If-Match` | `ai/patterns/conditional-requests.md` |
| 8e | batch-endpoint-contract-drift | an array in, one status out | `ai/patterns/api-contract.md § Bulk / batch endpoints (API-3)` |
| 8f | field-selection-drift | only when `?fields=` is a declared convention: reads that ignore it | `ai/patterns/api-contract.md § Field selection / expansion (API-5)` |
| 8g | security-header-drift | routes without the headers the rest send; never which are right | security pack |

**Judgement a search cannot make.** Mass nouns (`/media`, `/staff`) are not singular drift; `/transfer` and `/review` can be nouns. A deep path is wrong only when the child's id works without the parent's. Timeouts may differ between an export and a lookup: compare the same kind of call, and learn each library's unit first (30 is seconds in one, milliseconds in another). Worse than any mismatch, so report it first: a call with **no** timeout, a POST retried without an idempotency key, a backoff with no jitter, retries at several layers (three times three is nine).

## Output

One row each. Under `/polish` they go to `ai/polish/_api-decisions.md`, grouped by subclass.

```yaml
class: api-consistency
subclass: <from the tables>
endpoint: <METHOD /path>
file: <path:line>
canonical: <the convention, and where it is written>
divergence: <what this one does; the sibling it contradicts>
closure_verb: <from the first table; leave the key out on a routed row>
routed_to: <second table only>
risk: low | medium | high
```

The 15 verbs are a closed list: Refract's `validate-polish-artifacts.sh` refuses the whole file for any other. Say which rows could not be checked and why.

## Rules for the fix

- A renamed field or path, or a changed envelope, breaks clients: `risk: high`, an ADR, the new form added beside the old, `Deprecation` announced, the old removed in the next major version.
- One finding, one commit; the spec changes in the same commit; contract tests stay green.
- No finding without its endpoint, line and written convention. Invent neither a convention nor a verb.
