# ai/audits/

Dated snapshots of audit runs. Never edited after they ship; a re-run is a NEW file.

- **Name**: the one its command gives, else `YYYY-MM-DD-<audit-type>.md` (a second the same day: `-2`). The `*-fix` commands and the next audit look for `*-<audit-type>.md`.
- `ai/status.md` links the latest of each type. A later audit says which earlier findings closed.
- Past ~50 files, archive the oldest elsewhere and leave a manifest here.
