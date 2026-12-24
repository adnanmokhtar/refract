# data-exposure-scan: Rails

- **Error handler.** `rescue_from`, `config.exceptions_app`. **Debug.** `consider_all_requests_local = true` in `production.rb`; `web-console` or `better_errors` outside development is code execution.
- **Surfaces.** `Sidekiq::Web` with no route constraint.
- **Over-returning.** `render json: @user`; use `as_json(only:)` or a serializer.
- **Redaction.** `config.filter_parameters`; `params.inspect` logged by hand skips it.
- **Compare.** `ActiveSupport::SecurityUtils.secure_compare`.
