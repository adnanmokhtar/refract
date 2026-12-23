# One session reviews, a cheaper tool types: `/delegate` with OpenCode

Keep your main session as the one who writes the brief, runs the checks and reads the diff. Give the typing to a cheap, fast model in **OpenCode**, in its own process. Its reading and retries are billed to OpenCode or OpenRouter; your main plan pays for the brief and the review.

This is [`/delegate`](../commands/delegate.md) with `--to=opencode` and `--model=`. This page covers the connection, the model names that ran, and what a review caught.

---

## 1. Install and log in (once)

Install OpenCode as its site says: <https://opencode.ai>. Then:

```bash
opencode auth login          # OpenCode Go, OpenCode Zen or OpenRouter
opencode auth list           # is the login there?
```

Go and Zen are OpenCode's own plans. OpenRouter charges per token.

## 2. Find the model's name

```bash
opencode models | grep -iE 'deepseek|glm'
```

Names are written `provider/model`. These were tried with opencode 1.18.32 on 2026-09-27:

| `--model=` | Result |
|---|---|
| `opencode-go/glm-5.3-flash` | ran |
| `openrouter/deepseek/deepseek-v4.1-flash` | ran |
| `opencode-go/deepseek-v4.1-flash` | refused by the provider (see below) |

## 3. Delegate

```text
/delegate "make slugify() strip punctuation and collapse whitespace; add a test" \
  --to=opencode --model=opencode-go/glm-5.3-flash --gate="npm test"
```

- `--model` is required for OpenCode.
- `--gate` is a command the project already has. The tool runs it, then your session runs it again.
- One task in each run. If the sentence says "and then", make it two.

Read the diff and commit it yourself: nothing is staged or committed for you.

## What one run looked like

The same brief went to both models: one function, one test, the check `node --test`. It shows that the connection works. It does not rank the models.

| Model | Time | Check run again | What the review found |
|---|---|---|---|
| `opencode-go/glm-5.3-flash` | 67s | 2/2 pass | `"---"` became `"-"`. Its new test covered only the example in the brief, so it passed |
| `openrouter/deepseek/deepseek-v4.1-flash` | 91s | 2/2 pass | trims the dashes correctly |

Both turn `"Café"` into `"caf"`; the brief never mentioned accents. A green check proved only the example: that is why someone reads the diff.

## When something goes wrong

| You see | Cause |
|---|---|
| `This Go model requires Global regions…` | a setting in your OpenCode workspace (Privacy). Change it, or use the same model through OpenRouter |
| exit 2 before anything starts | `--model=` is missing |
| `shim denials: 2`, for `git worktree` and `git gc` | OpenCode's own housekeeping; it appeared on every run. Any other line in `shim-denials.log`, such as `git commit`, belongs in the review |
| exit 0 and an empty diff | usually a refused permission. Read `stdout.log` |
| the second round forgot the first | the relay cannot resume OpenCode, so each round starts fresh. Its brief must carry the task, the state and the findings |
| exit 6 | you ran it on the Refract repository itself |

## When not to use it

- The task needs this conversation. The tool sees only the brief and the files.
- Nobody will really read the diff.
- The work needs many agents at once (`/audit`, `/optimize`). Run it here; delegate its plan files one by one.
