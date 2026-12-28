# Node loggers

Name the receiver first: the Nest `Logger` over nestjs-pino, `PinoLogger`, raw pino, or winston. What each keeps is the table in `ai/patterns/structured-logging.md`; not there:

- Nest `Logger` `error(msg, err.stack)` keeps the stack, `error('msg', err)` drops the error (nestjs-pino 5.3, Nest 11.2).
- `{ error: err }` prints `{}` unless `serializers.error` is set.
- With no `genReqId` (pino-http, nestjs-pino, Fastify) the id is a per-process counter and an incoming `x-request-id` is ignored.
- `request.log` and `PinoLogger` carry the request's context; jobs, consumers and cron do not.
- Safe: `new ConsoleLogger({ json: true })` on Nest 11; a `pino-pretty` dev dependency whose transport is chosen only when the package is present.
- ESLint `no-empty` misses a catch that holds only a comment.

Capture: pino with a `{ write }` destination and `fastify.inject`; nestjs-pino `pinoHttp: [opts, stream]`, then `useLogger` and `flushLogs`; a winston `Stream` transport.
