# Phoenix and Ecto

- **Contexts are the boundary**: controllers, LiveViews and channels call `Orders.list/1`, never `Repo` or `Ecto.Query`. From 1.8 the generators pass a scope as first argument (`Orders.list_orders(scope)`): the tenant and user go there.
- **Changesets**: `cast/3` lists the fields a client may set; never `owner_id`, `role` or the tenant. `unique_constraint/3` and `foreign_key_constraint/3` only turn a database error into a message when the index exists under that name; otherwise it raises a 500. `unsafe_validate_unique` loses the race.
- `Repo.get!` raises and answers 404; `Repo.get` returns `nil`, a 200 `null` if nobody checks. `action_fallback` handles only returned tuples, not exceptions.
- Associations are not loaded until `preload`; using one raises, or in JSON fails to encode.
- `Ecto.Multi` and `Repo.transaction`: no outside call inside; `Oban.insert` in the same multi is an outbox.
- `update_all`, `insert_all` skip changesets and `updated_at`. `optimistic_lock/2` raises `Ecto.StaleEntryError`, a 409 through `phoenix_ecto`; under `If-Match` answer 412.
- **LiveView**: `mount/3` runs twice, over HTTP and then over the socket: subscribe and start work only when `connected?(socket)`. Permissions are checked in `mount` **and** in each `handle_event`, since a socket outlives a revoked login. Long lists use `stream/3`, or every row stays in the process memory.
- **Channels**: `join/3` checks the topic's tenant; the topic name comes from the client.
- **Processes**: `Task.async` is linked, so its crash ends the caller, and it is lost on restart; `Task.Supervisor.async_nolink` or Oban. One GenServer in front of all requests is a queue of one. `String.to_atom` on input fills the atom table and stops the VM.
- **Limits**: Hammer's and PlugAttack's ETS store counts per node; a cluster needs Redis. `conn.remote_ip` is the proxy's.
- **Streaming**: `send_chunked`, then stop when `chunk/2` returns `{:error, _}`; `Repo.stream` works only inside a transaction, which holds a connection for as long as the client reads.
- **Paging**: `where: {r.inserted_at, r.id} < {^t, ^id}`, ordered by both. `inserted_at` has whole seconds by default, so it ties often.
- **Tests**: with the SQL sandbox, a process the test did not start needs `allow/3`.
- **Routes and spec**: `mix phx.routes`; `mix openapi.spec.json` (open_api_spex), when the project has it.
