# Docker Swarm reference

Docs: https://docs.docker.com/engine/swarm/ . `docker stack deploy` reads the Compose v3 schema, not the latest compose-spec; `docker compose up` ignores most of `deploy:`. Replace registry, image and ports with the project's.

**Swarm is a fair place to stay and a poor place to go.** It is maintained but gets no large new features. This page is for projects already on it.

| Situation | Answer |
|---|---|
| On Swarm, needs met | Stay. A move nobody needs is only risk. |
| On Swarm, one of the missing things below became real | Move; `@infra-architect` picks the target, often a managed container service |
| Nothing chosen yet | Do not start here |

- **It has**: fixed replicas, rolling updates with automatic rollback, file-mounted secrets, overlay networks, a routing mesh, restarts.
- **It lacks**: autoscaling (only `docker service scale`), network policy per service (overlay separation is the only wall), admission policy, most of the tooling other pages here name.

```yaml
version: '3.9'
services:
  api:
    image: registry.example.com/api:sha-abc123
    ports: ["80:3000"]
    secrets: [database_url]          # read from /run/secrets/database_url
    networks: [appnet]
    deploy:
      replicas: 3
      update_config: { parallelism: 1, delay: 10s, order: start-first, failure_action: rollback }
      restart_policy: { condition: any, delay: 5s }
      resources:
        reservations: { cpus: '0.25', memory: 256M }
        limits: { memory: 512M }
      placement: { constraints: [node.role == worker] }
    healthcheck:
      test: ["CMD", "node", "-e", "require('http').get('http://localhost:3000/health', r => process.exit(r.statusCode===200?0:1))"]
      interval: 30s
      timeout: 5s
      retries: 3
secrets:
  database_url: { external: true }
networks:
  appnet: { driver: overlay }
```

- `order: start-first` starts the new task before the old one stops; the health check decides when it is ready. Without a health check a broken image replaces a good one.
- `restart_policy.max_attempts` makes a task give up: after that many crashes it stays down.
- Managers: 3 or 5, never an even number, never on a public network.
- A local volume belongs to one node: a task that moves finds it empty. Production state goes to a managed store, or is pinned to a labelled node with a backup.

**Forbidden**: secrets as env vars or in git, `:latest`, local volumes for production state.
