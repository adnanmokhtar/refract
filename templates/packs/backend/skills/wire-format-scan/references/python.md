# Python: what changes a value

**DRF**: `COERCE_DECIMAL_TO_STRING` is on by default (`"10.10"`); False renders `10.1`. `DecimalField` refuses extra digits on input but rounds half to even on output (10.125 is 10.12). A time without a zone is read in `TIME_ZONE`. `DjangoJSONEncoder` cuts microseconds to milliseconds. `quantize` and `round()` with no mode are half to even: does the code or the spec say so?
**Naive time.** `USE_TZ = False`, `datetime.now()`, `datetime.utcnow()`, a SQLAlchemy `DateTime` without `timezone=True`: stored and sent with no zone.
**pydantic 2 / FastAPI**: a `Decimal` is a string (a float in version 1); `PlainSerializer(float)` or a `field_serializer` returning `float` undoes it. A naive `datetime` is accepted and sent back naive; an integer is read as an epoch in UTC; `AwareDatetime` refuses naive. `response_model` drops undeclared keys.
**json.dumps** refuses a `Decimal`, so producers call `float()` first: read each payload.
`python -W error::RuntimeWarning manage.py test` fails on a naive time saved by Django.
