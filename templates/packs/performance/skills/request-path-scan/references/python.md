# request-path-scan on Python

**Async** (FastAPI, Starlette, Django ASGI): one event loop. A sync `def` endpoint runs in a pool of 40 threads. **Sync** (Django, DRF, Flask on gunicorn): one worker per request, one GIL per process; there is no loop to stall, so slow work is lost capacity.

| § | Search for | Good shape |
|---|---|---|
| 1 | two `await` lines in a row | `asyncio.gather`, `TaskGroup` |
| 2 | `gather(*`, `create_task(` in a loop | `asyncio.Semaphore`, `ThreadPoolExecutor(max_workers=` |
| 3 | `requests.post(`, `redis.get(` in a loop | `mget`, a pipeline, the batch endpoint |
| 4 | in `async def`: `requests.`, `time.sleep(`, `psycopg2`, `boto3`, `open(`, `.objects.get(` | `httpx.AsyncClient`, `AsyncSession`, Django `aget`, `sync_to_async` |
| 5 | `hashlib.pbkdf2_hmac(`, `bcrypt.hashpw(`, `Image.open(` | `ProcessPoolExecutor`, a task queue |
| 6 | `.fetchall()`, `json.loads(raw)` then `model_validate` | `StreamingResponse`, `model_validate_json`, a byte cap |
| 7 | `boto3.client(`, `httpx.Client(`, `requests.Session(` in a view | module scope, app lifespan |
| 8 | `TypeAdapter(` in a function. `re` caches its own patterns | module scope |
| 9 | `logger.debug(f"` | `logger.debug("x %s", x)` |
| 11 | `if x in some_list` in a loop, `.pop(0)`, `sum(lists, [])` | `set`, `deque` |
| 12 | `requests.` or `httpx.` with no `timeout`, `timeout=None` | `timeout=(3, 10)` |
| 13 | `uvicorn.run(`, `--timeout-keep-alive` | above the proxy's idle time |
| 14 | `asyncio.Queue()`, `queue.Queue()` with no `maxsize` | a bound with refusal |
| 16, 17 | `SESSION_ENGINE`, `locmem`, `@lru_cache` on changing data | Redis cache and sessions |
| 18 | `slowapi`, `flask_limiter` with no `storage_uri` | `storage_uri=redis://` |
| 19 | `FileSystemStorage`, `MEDIA_ROOT`, `.save(os.path.join(` | object storage |
| 20 | `BackgroundScheduler(`, `AsyncIOScheduler(`, `celery … -B`, `manage.py migrate` or `alembic upgrade` at start | one beat process, a release step |
| 21 | `InMemoryChannelLayer` | `channels_redis` |
| 22 | `BackgroundTasks`, `add_task(`, `asyncio.create_task(`, `threading.Thread(` | Celery or an outbox |
| 23, 24 | `worker_prefetch_multiplier`, `acks_late`, `autoretry_for`, `visibility_timeout` | prefetch 1 with `acks_late` for long tasks; an idempotency key |

Defaults: `requests` has no timeout. Celery prefetch multiplier 4. Django's migrate and Alembic take no cross-process lock.
Linter: `ruff check --select ASYNC,PERF,S113,G004`. Proof of a stall: `PYTHONASYNCIODEBUG=1`; the GIL: `py-spy record --gil`. A free-threaded build changes §5.
