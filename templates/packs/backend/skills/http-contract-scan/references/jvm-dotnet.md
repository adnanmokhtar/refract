# JVM and .NET: what the framework does by default

**Spring.** A `@PostMapping` answers 200 unless `@ResponseStatus` or `ResponseEntity.created(uri)`, and only the second sends `Location`. A returned `null` is a 200 with no body; an empty `Optional` too. `Pageable` caps the size at 2000 (`spring.data.web.pageable.max-page-size`) and takes any sort from the client; with no `@SortDefault` there is no order. `@RequestMapping` with no method answers every verb.
**ASP.NET Core.** `Ok(null)` and a returned `null` are 204, not 404. `CreatedAtAction` sends `Location`; `StatusCode(201)` does not. `Skip/Take` with no `OrderBy` pages in no fixed order.
**Outbound.** `HttpURLConnection` and .NET `HttpClient` turn a redirected POST into a GET; Java's `HttpClient` follows none by default. An `HttpResponseMessage` read with `ResponseHeadersRead`, an OkHttp `Response` or an `InputStream` body must be closed on every path.
