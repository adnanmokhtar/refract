# Docker reference

**Base image majors expire.** Read the runtime's schedule (Node: https://nodejs.org/en/about/previous-releases), never a version from memory. An expired base still builds green, and a digest pin freezes it that way.

## Generated + native dependencies

The image builds, then the container crashes on its first request. Ask before writing the file:

1. **Is something generated or compiled at install time** (ORM client, protobuf stubs, native addons, wheels with C code)? Generate after its inputs are copied in, so after `COPY . .`.
2. **Is the libc the same in both stages?** Alpine is musl, the default images are glibc. One base, or build for the runtime's target.
3. **Would a prune or a narrow `COPY --from` delete it?** Generated files often sit in `node_modules` with no entry in any manifest. Copy them by name.

Only starting the container and calling one real path proves this.

## Rules

- Multi-stage, non-root final user, no compiler in the runtime image, `@sha256` in production, never `:latest`.
- `CMD` in exec form (`["node", …]`): the shell form swallows SIGTERM, so nothing drains.
- Build secrets: `RUN --mount=type=secret,id=npmrc,target=/root/.npmrc …`; an `ARG`, `ENV` or `COPY` of a secret stays in the image history.
- `.dockerignore` also holds `.env*`, `.claude` and `ai`.
- Expected size: Node or Python under 200 MB, Go or Rust under 50 MB, static frontend under 100 MB.
- CI scans, signs (`cosign`) and can attest (`--sbom=true --provenance=true`).
- Kubernetes ignores `HEALTHCHECK`: declare probes in the pod as well.
- In Compose, `depends_on` waits for readiness only with `condition: service_healthy` and a health check on the other service.
