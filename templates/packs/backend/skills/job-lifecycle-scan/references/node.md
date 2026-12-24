# Node schedulers and queues: defaults

**`@nestjs/schedule`** (on npm `cron`). `@Cron` overlaps itself unless `waitForCompletion: true`. `@Interval` is `setInterval`: it always can. A throw is caught and logged, nothing more. No `timeZone` means the process zone. Nothing is stored: a fire time with no process up is gone.
**npm `cron`.** Same defaults; `waitForCompletion` is also the 10th positional argument. A tick delayed by more than 250 ms is skipped with a warning.
**node-cron.** Overlaps unless `noOverlap: true`; `timezone` option.
**BullMQ.** Compare each `job.data` field the worker reads with every `add()`: nothing checks them. `attempts` unset is one try. The failed set is kept unless `removeOnFail`. A job scheduler or `repeat` can overlap a long run when worker concurrency is above 1. Values go through JSON: `Date` becomes a string, a class loses its methods. `findOneOrFail`, `findUniqueOrThrow` and the like throw on a missing row. A failure is visible only through a `failed` listener, `QueueEvents` or someone reading the failed set; a base processor's listener counts only if the framework registers inherited ones.
