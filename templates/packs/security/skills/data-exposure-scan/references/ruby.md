# data-exposure-scan: Rails

- `consider_all_requests_local = true` in `production.rb`; `web-console` or `better_errors` outside development is code execution. `Sidekiq::Web` with no route constraint.
- `render json: @user` returns every column. `config.filter_parameters` does not cover `params.inspect` logged by hand.
- Compare: `ActiveSupport::SecurityUtils.secure_compare`.
