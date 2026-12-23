# Node loggers

Name the receiver first: the Nest `Logger` over nestjs-pino, `PinoLogger`, raw pino, or winston. What each writes, measured on
pino 10.4, pino-http 11, nestjs-pino 5.3, Nest 11.2, Fastify 5.12, winston 3.19. Run the capture again on another major.

| Call | Written line |
|---|---|
| Nest `error(err)`, `error(msg, err.stack)`, `error({ err }, msg)` | type and stack kept |
| Nest `error('msg', err)`, raw pino or `PinoLogger` `error('msg', err)` | err dropped |
| `` error(`... ${err.message}`) ``, `{ err: String(e) }` | text only, stack and type lost |
| pino `error(err, msg)`, `error({ err }, msg)` | kept |
| `error({ error: err }, msg)` | `{}` unless `serializers.error` is set |
| winston `error(err)` with no `format.errors({ stack: true })` | `{"level":"error"}` |
| request id with no `genReqId` (pino-http, nestjs-pino, Fastify) | a per-process counter; an incoming `x-request-id` is ignored |

`request.log` and `PinoLogger` carry the request's context; jobs, consumers and cron do not. `new ConsoleLogger({ json: true })` is
structured on Nest 11. A dev dependency on `pino-pretty` whose transport is chosen only when the package is present is safe. ESLint
`no-console` finds stdout; `no-empty` misses a catch that holds only a comment.

Capture: pino with a `{ write }` destination and `fastify.inject`; nestjs-pino `pinoHttp: [opts, stream]`, then `useLogger` and
`flushLogs`; a winston `Stream` transport.
