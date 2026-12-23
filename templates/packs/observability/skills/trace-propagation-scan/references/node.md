# Node tracing

- Start: CommonJS `node --require ./tracing.js`; ESM needs both `--experimental-loader=@opentelemetry/instrumentation/hook.mjs` and
  `--import ./telemetry.js`. In `main.ts` the tracing import comes before `@nestjs/core`, `@nestjs/platform-*`, `fastify`, `express`.
- `auto-instrumentations-node` covers http, undici (native `fetch`), kafkajs, amqplib, aws-sdk, pg, mysql2, ioredis, redis, knex,
  nestjs-core, pino, winston. It has no BullMQ and no Fastify entry. MikroORM, TypeORM and Knex ride the driver's.
- BullMQ: `telemetry: new BullMQOtel('name')` on the `Queue` and on the `Worker`. Manual: `propagation.inject` on publish,
  `context.with(propagation.extract(ROOT_CONTEXT, headers), handle)` on consume.
- A buffer drained by a timer keeps the trace only when `context.active()` was captured at enqueue.
- JS SDK 2.x takes span processors in the constructor. Exporter for tests: `InMemorySpanExporter` with `SimpleSpanProcessor`.
- `pino.destination({ sync: false })` and `process.exit` may lose the last line: run it before you claim it.
- Datadog, New Relic and Elastic load first: `--require dd-trace/init`, `-r newrelic`, `elastic-apm-node/start`.
