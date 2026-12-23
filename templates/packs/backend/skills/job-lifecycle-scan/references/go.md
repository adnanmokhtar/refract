# Go schedulers: defaults

**robfig/cron v3.** Runs overlap unless the chain has `cron.SkipIfStillRunning` or `cron.DelayIfStillRunning`. The zone is the process's unless `cron.WithLocation` or a `CRON_TZ=` prefix. A panic in a job stops the process unless `cron.Recover` is in the chain. Errors are not returned: the function must record its own failure. Nothing is stored across a restart.
**asynq.** Payloads are bytes the handler decodes; a decode error on an old payload is retried like any other unless the handler returns `asynq.SkipRetry`.
