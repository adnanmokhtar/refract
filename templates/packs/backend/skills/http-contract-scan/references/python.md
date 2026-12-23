# Python: what the framework does by default

**DRF.** A generic create view sends `Location` only when the serializer has a `url` field; a hand-written `Response(…, status=201)` sends none. A viewset over a queryset with no `order_by` and no model `Meta.ordering` pages in no fixed order: rows repeat or vanish. An ordering on one non-unique column still ties. PUT with omitted fields keeps the old value when the model field has a default, so it behaves like PATCH. `partial=True` in `update()` skips required fields on PUT. A bare `path()` view answers GET unless `@require_POST`, `@api_view(["POST"])` or the class limits it. `CursorPagination` needs an ordering that is unique.
**Django.** `.filter(…).first()` returned as JSON is a 200 `null`.
**FastAPI.** Every POST answers 200 unless `status_code` is given. A route returning `None` answers 200 `null`; `status_code=201` sets no `Location`. A dependency used twice in one request runs once, so a side effect inside it happens once (`use_cache=False` changes that).
**Spec.** A serializer or model that requires a field the committed spec marks optional: compare them field by field.
**Outbound.** `requests` follows a redirect on POST as a GET; `allow_redirects=False` clears it. `httpx` does not follow by default. `requests.get(…, stream=True)` outside `with` holds the connection until it is collected.
**Gate.** `python -W error::django.core.paginator.UnorderedObjectListWarning manage.py test` fails on an unordered page.
