# Docker Swarm reference

For projects already on it. Swarm is maintained but gets no large new features: needs met, stay; one of the missing things below became real, `@infra-architect` picks the target; nothing chosen yet, do not start here.

- **It lacks**: autoscaling (only `docker service scale`), network policy per service (overlay separation is the only wall), admission policy.
- `docker stack deploy` reads the Compose v3 schema, not the latest compose-spec; `docker compose up` ignores most of `deploy:`.
- `update_config: { order: start-first, failure_action: rollback }` with a `healthcheck`: without one a broken image replaces a good one.
- `restart_policy.max_attempts` makes a task give up: after that many crashes it stays down.
- Managers: 3 or 5, never an even number, never on a public network.
- A local volume belongs to one node: a task that moves finds it empty. Production state goes to a managed store, or is pinned to a labelled node with a backup.
- Secrets are files under `/run/secrets/`, never env vars or git.
