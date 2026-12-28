---
description: "Turns a VALIDATED entry of ai/dynamic/decisions-pending.md into a numbered ADR in the folder this project keeps its ADRs in, after you approve the draft. Not for a decision that was never pending (/add-adr) or a code shape (/promote-pattern)."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /promote-decision [id]

No id: list the `VALIDATED` entries of `ai/dynamic/decisions-pending.md` and ask which.

**Refuse:** the direction is not chosen, or the entry is below `VALIDATED` (held 2 weeks, at least one implementation). It contradicts an accepted ADR and the user has not said "supersede": stop and ask.

## 1. Find the home. Never assume `ai/decisions/`

```bash
KS="${KS:-.claude/skills}"; [ -f "$KS/decision-record-scan/scripts/adr-index.py" ] || KS="$HOME/.claude/templates/packs/learning/skills"
python3 -I "$KS/decision-record-scan/scripts/adr-index.py" . --list    # id, file, status, superseded_by, supersedes; the ledger on stderr says how the home was chosen
```

The home is the folder of those files; the next number is the highest + 1, four digits. No home: ask once, `ai/decisions/` or the folder the user names. Two folders tie and no index declares one: ask, naming both. No engine, or exit 2: list `docs/decisions`, `docs/adr`, `doc/adr`, `adr`, `architecture/decisions`, `ai/decisions`, print `adr-index NOT-RUN`, and ask before writing.

## 2. Draft, show, write

`@knowledge-curator`, mode `promote`, with the entry, the home and one existing ADR for its shape:

1. Drafts `<home>/<NNNN>-<slug>.md`: context, decision, status `Accepted`, date, consequences, alternatives considered; `user_decision_quote:` when it settles a difference between an old and a new system. It supersedes one: `Supersedes: <id>` here and `Superseded by: <new id>` there.
2. **You show it; the user approves.**
3. The pending entry becomes `PROMOTED → ADR-<NNNN>` with date and path. It is never removed.
4. One line in `ai/_decision-index.md` or the index the home declares; `ai/status.md` § Recent Changes when today's way of working changed; in `ai/dynamic/promotions.md` the line `adr <path> ← ai/dynamic/decisions-pending.md:<line>`, the implementation as evidence, the user's words as `confirmed:` ([`learning-sink.md`](../../../snippets/learning-sink.md)).
5. `@knowledge-curator` mode `regenerate`.

## 3. Check before you say done

Stop and name what fails: half promoted is worse than not promoted.
- `--list` shows the new number, `accepted`, in the home. In another folder: remove the file you wrote and stop.
- No placeholder is left; a superseded pair is linked both ways.
- `PROMOTED → ADR-<NNNN>` is in `decisions-pending.md` once, under the entry's heading.
- One index line, one `promotions.md` line, and `ai/_session-digest.md` lists the new ADR.

Report: the ADR's path and number, the pending entry's state, the index line, the superseded pair.
