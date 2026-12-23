---
name: edge-error-scan
description: "Use when asked to audit, review or check how an API or service answers errors, or when clients get a 500, an HTML page or a different error shape than expected. Finds failures that leave with the wrong status or outside the shared error shape. Read-only."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: edge-error-scan

Finds the failures an API answers wrongly: the handler is fine, the place that turns errors into responses is not.

## Run

1. **Find the shared error handler of each service**: the filter, middleware, exception handler or advice, and where it is registered. With a shell: `bash <this skill's folder>/scripts/edge-error-scan.sh <server roots>` from the repository root. `EE0` lists the handlers, `EE<class>` lines are hits, the last lines name classes with no hit and lanes that failed (not looked at). Without a shell, or for about 40 files or fewer: read every file whole, starting with the settings and the bootstrap.
2. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md), [rust](references/rust.md). It says what the framework answers when nothing handles an error, and which error classes the ORM throws.
3. **Walk ten failures through each service**: unknown route, wrong method, broken JSON, wrong content type, failed validation, missing row, duplicate, illegal state, uncaught exception, a dependency down. For each, name the code that answers and the status, content type and body it sends. A step no code answers is the framework's default.
4. Read every catch-all handler whole. One wrong handler is one finding with N throw sites.

Report when a client request can cause the failure and the answer differs from the declared contract, or, with none declared, from what the service's other errors look like. A default is evidence: cite the settings line or the bootstrap where the handler should be registered. If one link is unread, print the row as unconfirmed with the request that settles it.

## Classes

**§1 A catch-all flattens the status.** It turns the framework's own 400, 404, 413, 415 or 429 into a 500, or every failure into a 400. Safe: it keeps the status of framework exceptions before its 500 branch, or hands them to the default handler. Prove (V345): send each. High.

**§2 An error class nobody maps.** The ORM's not-found, unique, foreign-key, not-null, check or stale-version error, or the project's own error family, reaches the 500 branch from client input. Check where the handler imports the class from: a project class with the same name hides the gap. A check before the insert does not cover two requests at once. Safe: one mapper every path goes through; a truly internal failure. Prove (V330): random id, duplicate, bad foreign key, stale version, on the production database engine. High; medium when only a race reaches it.

**§3 The handler speaks another framework's API.** Express calls (`.json`, `.sendStatus`) in a filter on the Fastify adapter throw inside the filter, so every error is a 500. Safe: `.status()`, `.redirect(url, code)` and `.raw` on Fastify. Prove (V345, V346). High; blocker in a migration.

**§4 An error escapes the framework.** A rejected promise, a panic, a background thread or a middleware that does not await the next step ends the process or the connection, or answers 404. Safe: a wrapper on every async route; a recover layer on the router that serves the API. Prove (V345): throw, then one healthy request. Blocker on a crash; else high.

**§5 The reply goes wrong.** Sent twice, never sent, sent empty from a timer, or the code runs on after the error answer. Read what follows the missing `return`: only a log is low, a write is high. Safe: every branch sends or throws; a send without `return` inside a Nest controller. Prove (V345) with a timeout and the logs captured. High.

**§6 No shared handler, or failures that bypass it.** Ask this of every service, not only of code that looks wrong: which handler is registered? With none, each error leaves in its own shape: the framework's JSON for its exceptions, plain text or an HTML page for the rest, and hand-written bodies in views. Report it once, on the settings or bootstrap line where the handler belongs. Also ask which failures never reach an existing handler: body parsing, routing, the framework's own validation answer, a proxy page. Safe: a handler that covers every failure class; a server-rendered HTML site; one documented validation status. Prove (V345): the ten failures. High on an API others call; medium inside.

**§7 A throw that breaks the shape.** An exception built with a raw object, a thrown string or object, an RPC error with no code. Safe: the shared handler rebuilds every body; a documented old shape; GraphQL's 200 with `errors[]` and a mapped code. Prove (V345): compare the body with the shape. Medium.

**§8 A provider's status passed on.** The provider's 401 logs our user out, its 404 says our record is missing. Safe: a documented proxy; provider errors mapped to our 502, 503 or 424 with our own code. Prove (V354): a stub answering 401, 404, 429. Medium; high for 401.

## Another skill's class

What an error body leaks is security's; a swallowed error or a local catch that changes the cause is code-quality's; a 5xx nobody logs is observability's; a missing row answered 200 is `http-contract-scan` §2; validation that never ran is `validation-boundary-scan`. One line naming the owner; if its pack is not installed, report it here as an ordinary finding.

## Output

```
edge-error-scan: <framework, ORM, versions> · handler of each service <file:line | none> · script | read by hand
<file:line>  <severity>  §<n>  <failure> → <status, type, shape>; expected <…> (<contract source>). Fix: <in the shared handler>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the open link and the request that settles it>
§1 checked (<hits> → <findings>) · … · §8 …     (or N/A <reason> · not run <reason> · unread <n> hits)
```

Print all eight. A test that builds its own filter or app proves nothing about what ships. Never hide a row instead of fixing it: a blanket catch that answers 200, every unknown error as 400, a test that accepts 500.
