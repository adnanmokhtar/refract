# Python: Django + DRF, SQLAlchemy

- **Declaration:** `class XStatus(models.TextChoices | Enum | StrEnum)`; `models.CharField(default=…)`
- **Declared edges:** django-fsm `@transition(source=, target=)`; `transitions` `add_transition` and trigger/source/dest dicts
- **Writes the script reads:** `obj.status =`, `.update(status='b')` after `.filter(status='a')`, `create(status=…)`
