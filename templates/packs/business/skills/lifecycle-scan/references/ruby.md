# Ruby: Rails

- **Declaration:** `enum status: {…}` / `enum :status, […]`; AASM `state :x, initial: true`
- **Declared edges:** AASM `event … transitions from:, to:`
- **Writes the script reads:** `self.status =`, `update(status: :b)`, `update_column(:status, …)`
