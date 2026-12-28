---
name: api-contract
description: "The one answer shape, URL naming, what counts as a breaking change, bulk and field selection, and publishing the first contract. Open it before adding or changing a route."
kind: ai-pattern
pack: backend
---

# Pattern: API contract

> **Hard rule:** every answer uses the one shape this project chose; what is sent is a declared type, never the database entity; a change in the "NO" rows below needs a new version, never a silent edit.

**Not for** an API whose only client you own and deploy together, or types shared by code generation with a check in CI.

## Response envelope

One decision, written once in `ai/api-conventions.md`. An error body follows one of these, never both:

- **project-envelope**: `{ data, meta, error }` or `{ status, code, message, data, meta }`, the same for success, list and error.
- **problem-details**: success bare or wrapped, errors as `application/problem+json` (RFC 9457), field errors in an `errors` member.

`code` is stable and read by machines; `message` may be translated, and no client compares it.

**Money** is a decimal string or minor units with a currency, a **64-bit id** is a string, never a JSON number (`wire-format-scan`). **A list row** is its own small type. **Input**: `request-validation.md`.

## Resource naming and URL structure

- Plural nouns, at most three levels; a child you can address alone gets its own path. `media`, `series`, `info`, `analytics`, `staff` are right as they are: a check for a final "s" cannot see this.
- Case: what the project declares. Nothing declared: kebab-case paths (Zalando #129; Google's AIP-122 says camelCase, so pick one). Query and body names are their own decision.
- An action that is not a field change: `POST /orders/42:cancel` (AIP-136), or `POST /orders/42/cancellations` when you want a record of it.
- No personal data or guessable number in a path.

**Consistency beats correctness.** In an API that exists, the convention is what it already does: write it down and make new routes match. Renaming one path is a breaking change. Fix at once only what is wrong, not unfashionable: a GET that changes data, personal data in a path.

## Evolution rules

| Change | Safe? |
|---|---|
| Add an optional response field, an optional input, an endpoint; accept more than before | Yes |
| Add an error `code` or an enum value | Only if clients handle an unknown one: check a real client |
| Remove, rename or retype a response field | NO |
| Add a required input; refuse what was accepted | NO |
| Change an existing `code`; change a path or method; change what a field means | NO |

NO means a new version, or add beside, move clients, then remove (`api-versioning.md`). This is the only copy of the table.

## Bulk / batch endpoints (API-3)

State one of two, and make the status agree. **All or nothing**: one transaction, `200` or one `4xx`. **Per item**: `207`, or a documented `200`, with `results[]` of `{ id or index, status, code, error? }` in the order sent. Cap the size (`413`). One `Idempotency-Key` covers the batch and replays the same results.

## Field selection / expansion (API-5)

Optional. One spelling everywhere (`fields`, `expand`) or none. Choose from the response type's fields, never the table's columns. An expanded relation is loaded in one batch, has a depth limit and passes the same permission check.

## Size and compression (PERF-2, PERF-4)

A body limit per route. Compress text above about 1 KB with `Vary: Accept-Encoding`; never a body that holds a secret next to text the caller controls (BREACH).

## Publishing the contract — the first delivery

A new resource has no earlier version to compare, so every tool is silent. Commit `api-snapshots/openapi.v1.json` (`api-snapshot`) and a README beside it with what a spec cannot say:

| Lane | Publish | Decided in |
|---|---|---|
| Envelope branch | `project-envelope` or `problem-details` | here |
| Error `code` vocabulary | every code this resource can send | `error-handling.md` § Status mapping |
| Pagination mode + spelling | cursor or offset, meta keys, parameter names | `pagination.md` § Rules |
| Undiffed routes | streams and events, with their record shape | `api-snapshot` |

No such folder: say `contract: unpublished — consumers derive from source`.

Who breaks: `@api-contract-sentry` in the client's repo, `/sync-contract` across a workspace. A contract test against the shipped shape is the proof; a client that compiles is not.
