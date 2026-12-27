---
purpose: What to look for in one stack or one kind of file. code-reviewer reads the row of the stack the diff is in, and no other.
---

# Stack cues for `code-reviewer`

Read the row of this diff's stack only. `.claude/references/<framework>.md` adds to it when the project has one.

## Server

| Stack | Look for |
|---|---|
| Node (NestJS, Express, Fastify) | The pipe, filter and adapter the bootstrap really registers, not one a test builds. `@IsOptional()` lets `null` through. An unawaited call in a handler. Queries sent side by side inside one transaction, which share its one connection. A framework import in the core layer against the project's rule. String tokens for injection. Logic in the controller. A response outside the project's envelope |
| Python (Django, FastAPI) | Logic in the view. No serializer or `response_model`. A relation read in a loop with no `select_related` or `prefetch_related`. A view with no permission declared. A blocking call inside `async def` |
| PHP (Laravel) | Input read without a FormRequest. A lazy relation in a loop. A model returned raw where the project shapes it with a resource |
| Ruby (Rails) | Unfiltered params. No policy object where siblings have one. A relation in a loop with no `includes` |
| Go (chi, gin, fiber) | An error dropped, or wrapped without `%w`. `context` not passed down. `panic` in a library. A goroutine nobody ends |
| JVM (Spring Boot, Quarkus, Micronaut) | An entity returned from a controller. A transaction that starts below or above the service. A body with no validation. Field injection |
| .NET | No `CancellationToken` on an async endpoint. `.Result` or `.Wait()`. An error outside `ProblemDetails` or the project's shape. Two validation styles |

## Screen

| Stack | Look for |
|---|---|
| React | An effect with a missing input, or with no abort or cleanup. `fetch` in a component where siblings use a hook. An index as key on a list that changes. Memo with no reason |
| Vue | Untyped props or emits where siblings type them. Logic in the template. A destructured prop that lost reactivity. Direct DOM work |
| Angular | A subscription never ended. No `OnPush` where siblings have it. Old control flow in a project that moved to `@if` and `@for` |
| Svelte | `window` on a server path. State that does not update when its source changes |
| Next, Nuxt | A browser-only API with no guard. Data fetched on the client that siblings fetch on the server. An indexed page with no title or metadata |

## Files that are not product code

| Kind | Look for |
|---|---|
| Workflow, pipeline | A failure hidden by `\|\| true` or `continue-on-error`. A test or gate that no longer runs. A secret given to a fork's code. An action not pinned |
| Dockerfile, compose | Root user. An unpinned base image. A secret in a layer. No health check where siblings have one |
| Kubernetes, Helm | A removed API version. No probe, limit or disruption budget. A name or port that matches nothing |
| Terraform | A change that replaces a database or a disk. Unpinned providers. State with no lock |
| Prompt, model call | User or fetched text treated as an instruction. Model output run, stored or shown unchecked. No token limit or timeout |
| A new package | Whether the project or the standard library already does it. Licence, last release, known holes, what it pulls in |
