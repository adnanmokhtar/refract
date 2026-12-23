# event-contract-scan: event stores and deserializers in other stacks

Read the part for the stack you found, then run `scripts/event-contract-stacks.sh`. Each hit is a candidate. Facts carry their row in
[`broker-semantics.md`](../../../../snippets/broker-semantics.md) (`EV`, `SZ`).

| Store or library | Safe | Not safe | § |
|---|---|---|---|
| KurrentDB .NET | `AppendToStreamAsync(stream, revisionRead, ...)` | `StreamState.Any` after a decision | 6 |
| KurrentDB Python | `append_to_stream(name, current_version=<read>, ...)` | `StreamState.ANY` after a decision | 6 |
| Marten | `FetchForWriting<T>(id)` then append | `AggregateStreamAsync<T>(id)`, decide, plain `Events.Append(id, ...)` | 6 |
| Marten daemon | `DaemonMode.HotCold` with several replicas | `DaemonMode.Solo` with several replicas | 9 |
| Axon, Python `eventsourcing`, Marten tables | the library owns stream uniqueness | | 7 |
| Axon `@EventSourcingHandler`, Marten `Apply` | changes state only | sends, calls, reads the clock | 9 |
| Jackson | Spring Boot's own mapper, `FAIL_ON_UNKNOWN_PROPERTIES` false | a plain `new ObjectMapper()` | 3 |
| System.Text.Json | default | `UnmappedMemberHandling.Disallow` on what comes in | 3 |
| pydantic | `model_validate_json` | `extra="forbid"` on what comes in; `json.loads` spread into a model or an ORM row | 2, 3 |

A typed deserialize does not check ranges, formats or business fields. Ruby and PHP stores (Rails Event Store, EventSauce): read by hand the expected version, the
uniqueness and where the projector saves its position.
