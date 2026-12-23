# request-path-scan on Node (Express, Fastify, NestJS, Next handlers)

One event loop per process, times `cluster` or PM2 workers, times replicas. ORMs do async I/O and never stall the loop, though building large results does. Read a default from the installed version before a row rests on it.

| § | Search for | Good shape |
|---|---|---|
| 1 | two `await` lines in a row; `for … await` | `Promise.all([a(), b()])` over a fixed set |
| 2 | `Promise.all(x.map(`, `forEach(async` (also drops errors) | `p-limit`, `p-map`, fixed chunks |
| 3 | `await` of `fetch`, `axios`, `redis.`, an SDK in a loop | `mget`, a pipeline, the batch endpoint, a per-request DataLoader |
| 4 | `readFileSync`, `existsSync`, `execSync` in a function | `fs.promises`, or read once at boot |
| 5 | `pbkdf2Sync`, `scryptSync`, `gzipSync`, `bcrypt.hashSync`, `JSON.parse(JSON.stringify(` | async crypto, zlib streams, `piscina`, a job |
| 6 | `.arrayBuffer()`, `.toArray()`, `Buffer.concat(chunks)`, `.toBuffer()` | `pipeline` with a byte count; check `Content-Length`, then count |
| 7 | `new Agent(`, `axios.create(`, `new Redis(`, `new S3Client(`, `new Stripe(` in a method | module scope or one DI singleton; outside a serverless handler |
| 8 | `new RegExp(`, `ajv.compile(`, `Handlebars.compile(`, `new Intl.` in a function | compile once |
| 9 | `console.log(`, `logger.debug(JSON.stringify(` | a level-guarded async logger |
| 10 | `runExclusive(`, `Mutex` around a call | copy under the lock, call outside |
| 11 | `.includes(`, `.find(`, `.indexOf(` in a callback or loop; `[...acc` | `Set`, `Map` |
| 12 | `fetch(` with no `signal`; `axios` with no `timeout` | `AbortSignal.timeout(ms)`; `timeout` in `axios.create` |
| 13 | `keepAliveTimeout`, `headersTimeout`, `bodyLimit`, `limit: '…mb'` | keep-alive above the proxy's idle time, headers above that |
| 14 | `new PQueue(`, `fastq(`, `under-pressure` | a bounded queue, 429 or 503 with `Retry-After` |
| 16 | `express-session` with no `store`; `randomBytes` for a secret | a Redis or database store; a key from env |
| 17 | `new Map()` at module or provider scope, `better-sqlite3`, `NODE_APP_INSTANCE` | the shared store; UUIDv7 or a sequence |
| 18 | `rateLimit(`, `ThrottlerModule`, `@fastify/rate-limit`, `class …Limiter`, `processing.add(` | `store`, `storage` or `redis` option; a unique constraint |
| 19 | `diskStorage(`, `multer({ dest`, `createWriteStream(`, `express.static(` | object storage |
| 20 | `@Cron(`, `@Interval(`, `cron.schedule(`, `SchedulerRegistry`, `migrationsRun` | one runner, or `pg_try_advisory_xact_lock` first |
| 21 | `@WebSocketGateway(`, `wss.clients`, `@Sse(`, `new PubSub(` | the Redis, Postgres or cluster adapter |
| 22 | `void send…(`, `.catch(() => {})`, `setTimeout(… retry` | BullMQ or an outbox row |
| 23 | `new Worker(`, `@Processor(`, `concurrency` | workers sized to the rate; queues split by job length |
| 24 | `attempts:`, `backoff`, `lockDuration`, no `jobId` or unique insert | a reserve in the effect's transaction |

Defaults: axios `timeout` 0. undici `fetch` has no total deadline, 300 s per phase, and its body timer restarts on every chunk. Node `keepAliveTimeout` 5 s through Node 26. BullMQ `concurrency` 1, `lockDuration` 30 s: sync work longer than that is delivered again. `@nestjs/schedule` runs in every instance.
Linters worth a run: `no-await-in-loop`, `n/no-sync`. At scale: the e2e suite under `node --trace-sync-io`.
