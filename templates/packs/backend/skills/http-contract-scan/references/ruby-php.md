# Ruby and PHP: what the framework does by default

**Rails.** `render json: x, status: :created` sends no `Location` unless `location:` is given. `find_by` returns `nil`, a 200 `null`; `find` answers 404. `match … via: :all` lets a GET change state. A relation with `limit` and no `order` pages in no fixed order.
**Laravel.** A returned model just created answers 201 with no `Location`; `->first()` returned is a 200 with an empty body, `firstOrFail` a 404. `paginate($request->per_page)` has no maximum. `latest()` ties on equal times: add the id. `Route::any` lets a GET change state.
**Outbound.** Guzzle turns a redirected POST into a GET unless `strict` is set; Faraday follows none without its middleware.
