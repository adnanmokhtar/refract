# Python: what the validator lets through

**pydantic 2**: `"false"`, `"0"`, `"no"`, `"off"` become False; `""` and `null` refused for a number; `"12"` and `"12.0"` become 12; `12.5` refused; `True` becomes 1. Unknown keys ignored unless `extra='forbid'`. `Optional[int]` with no default is required; `Optional[int] = None` is optional, and an explicit `null` reaches the code. A `dict`, `Any` or `Request` body is unchecked. A `list[...]` has no maximum without `max_length`.
**DRF**: the same boolean words; `""` and `null` refused; `"3.0"` becomes 3. Unknown keys dropped in silence. `required=False` still refuses `null` unless `allow_null`. `request.data["x"]` and `request.query_params` read in a view are unchecked. `serializer.save()` needs `is_valid()` first. A `ListField` or `JSONField` with no `child` checks no item.
**Settings**: `bool(os.getenv("X"))` is True for `"false"`. pydantic-settings parses correctly.
