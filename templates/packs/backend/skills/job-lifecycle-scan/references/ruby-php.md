# Ruby and PHP jobs: defaults

**Active Job.** A model argument is stored as an id and loaded again; if it is gone, `ActiveJob::DeserializationError` is raised before `perform`. `discard_on ActiveJob::DeserializationError` in `ApplicationJob` covers every job. No retry without `retry_on`.
**Sidekiq.** Arguments must be plain JSON. It retries 25 times by default.
**Laravel.** Scheduled tasks overlap unless `withoutOverlapping()` (its lock ends after 24 hours). The zone is the app's unless `->timezone()`; on a daylight-saving day a task may run twice or not at all. `SerializesModels` loads by id again and fails when the row is gone unless `$deleteWhenMissingModels = true`. A `failed()` method or the failed-jobs table is the record.
