# Docker reference

Docs: https://docs.docker.com/reference/dockerfile/ . BuildKit is the default builder; the command is `docker compose`, not `docker-compose`. Replace the base image and port with the project's.

**Base image majors expire.** Read the runtime's schedule (Node: https://nodejs.org/en/about/previous-releases) and do not copy a version from this page. An expired base still builds green, and a digest pin freezes it that way.

```dockerfile
# syntax=docker/dockerfile:1
FROM node:<major>-alpine AS build
WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN corepack enable && pnpm install --frozen-lockfile
COPY . .
RUN pnpm build && pnpm prune --prod   # code generation needs the source: after COPY . .

FROM node:<major>-alpine AS runtime   # same libc as the build stage; add @sha256 in prod
RUN addgroup -g 1001 app && adduser -D -u 1001 -G app app
WORKDIR /app
COPY --from=build --chown=app:app /app/node_modules ./node_modules
COPY --from=build --chown=app:app /app/dist ./dist
COPY --from=build --chown=app:app /app/package.json ./
USER app
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', r => process.exit(r.statusCode===200?0:1))"
CMD ["node", "dist/main.js"]
```

## Generated + native dependencies

The image builds, then the container crashes on its first request. Ask before writing the file:

1. **Is something generated or compiled at install time** (ORM client, protobuf stubs, native addons, wheels with C code)? Generate after its inputs are copied in.
2. **Is the libc the same in both stages?** Alpine is musl, the default images are glibc. Use one base, or build for the runtime's target.
3. **Would a prune or a narrow `COPY --from` delete it?** Generated files often sit in `node_modules` with no entry in any manifest. Copy them by name.

Only starting the container and calling one real path proves this.

## Rules

- `.dockerignore` holds at least `.git`, `.env*`, dependency and build folders, logs, tests' output, `.claude`, `ai`.
- `CMD` in exec form (`["node", …]`): the shell form swallows SIGTERM, so nothing drains.
- Caches: `RUN --mount=type=cache,target=<store> …`. Build secrets: `RUN --mount=type=secret,id=npmrc,target=/root/.npmrc …`; an `ARG`, `ENV` or `COPY` of a secret stays in the image history.
- Expected size: Node or Python under 200 MB, Go or Rust under 50 MB (distroless or scratch), static frontend under 100 MB.
- CI scans (`trivy image`), signs (`cosign`) and can attest (`--sbom=true --provenance=true`).
- Kubernetes ignores `HEALTHCHECK`: declare probes in the pod as well.
- In Compose, `depends_on` waits for readiness only with `condition: service_healthy` and a health check on the other service.

**Forbidden**: root as the final user, `:latest` in production, secrets in a layer, a compiler in the runtime image, a base on an expired major.
