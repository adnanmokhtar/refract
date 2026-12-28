# ai/dynamic/

What changes between sessions: the working draft. Append as you work; permanent knowledge graduates out.

| File | Holds | Graduates to |
|---|---|---|
| `learnings.md` | raw observations and corrections | `ai/conventions.md` |
| `learned-patterns.md` | code shapes being watched | `ai/patterns/` |
| `feedback-learned.md` | the user's corrections | `.claude/rules/` |
| `vocabulary.md` | terms with a meaning of their own here | `ai/core/glossary.md` |
| `decisions-pending.md` | informal decisions | `ai/decisions/` |
| `drift-log.md` | code that diverges from a rule | resolved in place |
| `interaction-log.md` | what each finished task did and decided | — |
| `changelog.md` | changes to `ai/` and `.claude/` (`post-commit-learn.sh`, `post-merge-learn.sh`) | `ai/status.md` when an API changed |
| `session-log.md` | one block a session, by the `Stop` hook `update-session-log.sh` | — |

`session-start.sh` prints the session digest, the learning queue, open high drift, ageing decisions and ready patterns; not `session-log.md`. The agents that promote entries come with the learning pack; without it, promote by hand at the threshold each file states.
