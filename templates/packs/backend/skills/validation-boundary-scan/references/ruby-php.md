# Ruby and PHP: what the validator lets through

**Rails.** `params[:x]` can be a string, an array or a hash: `permit(:x)` keeps scalars only, `permit!` keeps all. Unpermitted keys are dropped in silence unless `action_on_unpermitted_parameters = :raise`. `ENV["X"]` is a truthy string for `"false"`. `"12abc".to_i` is 12.
**Laravel.** `$request->all()` or `input()` after a Form Request brings back unchecked keys: use `validated()` or `safe()`. `array` with no `items.*` rule checks no item. `sometimes` and `nullable` differ: only `nullable` lets `null` in. `(bool) "false"` is true; `boolean()` reads it right.
