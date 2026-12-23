---
description: "Graduate a VALIDATED entry in decisions-pending.md into a numbered ADR in the project's detected ADR home."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /promote-decision [id]

Turns a decision that was made into a numbered ADR. No id: list the `VALIDATED` entries of `ai/dynamic/decisions-pending.md` and ask which. Code shapes go to `/promote-pattern`; a decision that was never pending goes to `/add-adr`.

**Refuse:** the direction is not chosen, or the entry is below `VALIDATED` (held 2 weeks, at least one implementation). It contradicts an accepted ADR and the user has not said "supersede": stop and ask.

## 1. Find the home. Never assume `ai/decisions/`

```bash
KS="${KS:-.claude/skills}"; [ -f "$KS/decision-record-scan/scripts/adr-index.py" ] || KS="$HOME/.claude/templates/packs/learning/skills"
python3 -I "$KS/decision-record-scan/scripts/adr-index.py" . --list > "${TMPDIR:-/tmp}/adr-list.tsv" 2> "${TMPDIR:-/tmp}/adr-list.err"
echo "adr-index exit $?"; head -3 "${TMPDIR:-/tmp}/adr-list.err"
HOME_DIR=$(awk -F'\t' 'NR==2 { sub(/\/[^\/]*$/, "", $2); print $2 }' "${TMPDIR:-/tmp}/adr-list.tsv")
NEXT=$(awk -F'\t' 'NR>1 && $1 ~ /^[0-9]+$/ { if ($1 + 0 > m) m = $1 + 0 } END { printf "%04d", m + 1 }' "${TMPDIR:-/tmp}/adr-list.tsv")
echo "ADR home: ${HOME_DIR:-none} · next number: $NEXT"
```

No home: ask once, `ai/decisions/` or the folder the user names. Two folders tie and no index declares one: ask, naming both. No engine, or exit 2: list `docs/decisions`, `docs/adr`, `doc/adr`, `adr`, `architecture/decisions`, `ai/decisions`, print `adr-index NOT-RUN`, and ask before writing.

## 2. Draft, show, write

`@knowledge-curator`, mode `promote`, with the entry and the home:

1. Reads the entry and one existing ADR, for its shape.
2. Drafts `<home>/<NNNN>-<slug>.md`: context, decision, status `Accepted`, date, consequences, alternatives considered; `user_decision_quote:` when it settles a difference between an old and a new system. It supersedes one: `Supersedes: <id>` here and `Superseded by: <new id>` there.
3. **You show it; the user approves.**
4. The pending entry becomes `PROMOTED → ADR-<NNNN>` with date and path. It is never removed.
5. One line in `ai/_decision-index.md` or the index the home declares; `ai/status.md` § Recent Changes when today's way of working changed; in `ai/dynamic/promotions.md` the line `adr <path> ← ai/dynamic/decisions-pending.md:<line>`, the implementation as evidence, the user's words as `confirmed:` ([`learning-sink.md`](../../../snippets/learning-sink.md)).
6. `@knowledge-curator` mode `regenerate`.

## 3. Check before you say done

Stop and name what fails.
- `adr-index.py . --list` shows the new number, `accepted`, in the home. In another folder: remove the file you wrote and stop.
- Every section is there, no placeholder is left.
- `PROMOTED → ADR-<NNNN>` is in `decisions-pending.md` once, and the entry's heading is still there.
- A superseded pair is linked both ways.
- One index line, one `promotions.md` line, and `ai/_session-digest.md` lists the new ADR.

Report: the ADR's path and number, the pending entry's state, the index line, the superseded pair.
