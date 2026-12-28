# Laravel: writes that slip past a guard in the code

- `Model::where(...)->update()` and `->delete()` fire no model event. `SoftDeletes` on an entry lets it vanish.
- `firstOrCreate` without a unique index loses to two requests at once.
- A trigger sits in a migration's `DB::statement`.
