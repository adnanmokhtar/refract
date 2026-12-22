# Task providers — set up `/task` for Trello / Jira / Linear / GitHub

`/task` pulls ONE task from your project-management tool and runs it end-to-end:
**fetch → normalize → execute (the routed command) → close its run record → write status back**. One command, swappable
backend. This guide is the setup + usage + troubleshooting reference.

- Command spec: [`commands/task.md`](../commands/task.md)
- Canonical TaskSpec + per-provider field maps: [`templates/integrations/task-providers.md`](../templates/integrations/task-providers.md)
- Per-tool adapter coverage: [`templates/tool-adapters/_task-integration-coverage.md`](../templates/tool-adapters/_task-integration-coverage.md)
- MCP provisioning: [`scripts/detect-mcp.sh`](../scripts/detect-mcp.sh)

---

## How it fits together

```
   /task <ref>           ← one command (globally symlinked, works in every repo)
       │
   resolve provider      ← from URL host / key prefix / the MCP wired in this repo
       │
   fetch + normalize     ← provider MCP if healthy, else REST fallback over .env creds
       │  → canonical TaskSpec (title, description, AC, subtasks, attachments, statusFlow)
       │
   route, then invoke    ──→  /add-feature · /fix-bug · /enhance-ui · /refactor · /optimize
       │                     (Skill tool; each writes the card's run record, reviewers stamped)
   close the record      ← requirements-check.py; the PR and the move to review pass card-record-gate.sh
       │
   write status back     ← in-progress → how-to-test comment → review/done
```

**Per-repo.** Each repo declares its own provider + creds in its own `.env`. A repo can
use Trello while the next uses Jira. The MCP is wired by `detect-mcp.sh`, gated on those creds.

| Provider | MCP package | `.env` vars |
|---|---|---|
| Trello | `@delorenj/mcp-server-trello` | `TRELLO_API_KEY`, `TRELLO_TOKEN`, `TRELLO_BOARD_ID` |
| Jira | `@aashari/mcp-server-atlassian-jira` | `ATLASSIAN_SITE_NAME`, `ATLASSIAN_USER_EMAIL`, `ATLASSIAN_API_TOKEN` |
| Linear | `@tacticlaunch/mcp-linear` | `LINEAR_API_KEY` |
| ClickUp | REST API v2 (official MCP `https://mcp.clickup.com/mcp` optional — OAuth only, capped per day) | `CLICKUP_API_TOKEN`, `CLICKUP_LIST_ID`, `CLICKUP_TEAM_ID` (custom ids only) |
| GitHub Issues | `ghcr.io/github/github-mcp-server` (universal, container) | `GITHUB_TOKEN` |

> ⚠️ Verify each non-Trello server's exact env-var names against its README — they vary.

---

## Setup (per repo, ~5 min)

### 1. Get your provider credentials

**Trello**
1. Create a Power-Up at <https://trello.com/power-ups/admin> → its **API key** tab → copy the key.
2. Token: visit (swap in your key) —
   `https://trello.com/1/authorize?expiration=never&scope=read,write&response_type=token&key=YOUR_API_KEY`
   → **Allow** → copy the token.
3. Board id: open the board, add `.json` to the URL, copy the top-level `"id"` — or list boards with the key+token via the API.

**Jira** — create an API token at <https://id.atlassian.com/manage-profile/security/api-tokens>; note your site (`yourco.atlassian.net`) and account email.
**Linear** — Settings → API → personal API key.
**ClickUp** — avatar → Settings → **Apps** → API Token → Generate (`pk_…`). The list id is the
number in the list's URL (`…/l/li/<list_id>`); the team (workspace) id is the first number in any
`app.clickup.com/<team_id>/…` URL. `/task` talks to ClickUp over its REST API with this token —
its official MCP signs in by OAuth only and allows as few as 100 calls a day, which one drain can
use up. In `task-flow.json`, `pickFrom` / `start` / `review` name **statuses** (ClickUp's board
columns), and `"priorityLabels": ["urgent", "high"]` ranks by ClickUp's own priority field.
**GitHub** — a PAT with `repo` scope.

### 2. Put them in the repo's `.env` (gitignored)

```bash
# Trello example
TRELLO_API_KEY=...
TRELLO_TOKEN=...
TRELLO_BOARD_ID=...
```
Confirm `.env` is gitignored (`git check-ignore .env`) so creds never get committed.

### 3. Wire the MCP

```bash
# from the Refract repo (or with detect-mcp.sh on PATH)
scripts/detect-mcp.sh /path/to/your/repo --apply
```
This writes `<repo>/.mcp.json` with a `trello`/`jira`/`linear` block whose `env` values are
**`${VAR}` references** — no secrets in the file (which IS tracked). It only wires providers
whose creds it finds in `.env`.

### 4. (Optional) Cursor + OpenCode

`detect-mcp.sh` writes Claude Code's `.mcp.json`. To use `/task` in those tools too:
- **Cursor** — `.cursor/mcp.json`, same `mcpServers` shape + `${VAR}` refs.
- **OpenCode** — `opencode.json` → `mcp.<name>` with `command: [..]`, `environment: { "VAR": "{env:VAR}" }`, `enabled: true`.

Both files are tracked → use env-var references, never literal secrets.

### 5. ⚠️ Load the env before launching (the #1 gotcha)

**The editor expands `${TRELLO_*}` from the shell it was launched in — it does NOT auto-read `.env`.**
Launch with the env loaded:
```bash
cd /path/to/your/repo
set -a; source .env; set +a        # exports the provider vars
claude                             # (or cursor / opencode) from this same shell
```
Or export the vars in your shell profile once. **Skip this and the MCP authenticates with
empty creds → 401.** (`/task` also self-heals this — see Troubleshooting.)

---

## Usage

```bash
/task https://trello.com/c/NBswBsfN     # do a specific card (URL)
/task PROJ-128                           # by key (Jira)
/task #57                                # GitHub issue in the current repo
/task next                               # top unstarted item assigned to you
/task plan PROJ-123                      # write the card's plan into the project, and stop
```

### Flags
| Flag | Effect |
|---|---|
| `--drain` | With `next`: work the pick lists, a session per card, until empty, a halt, or `--max=N` (default 5). |
| `--here` | With `--drain`, several refs or a refined batch: build the cards in this session, one after another. |
| `--sessions` | One full background session per card, opened and checked by this one, every question asked before the first build. It is what a call that builds more than one card does by itself; the flag asks for it where `"sessionPerCard": false` is set. |
| `--prompt-only` | Fetch + normalize, then **print a paste-ready prompt and stop** — no execution, no write-back. Hand it to another command/tool/agent. |
| `--to=<command>` | Dispatch directly to `/<command>` instead of routing through `/do`. |
| `--no-writeback` | Execute, but don't touch the source (no status move, no comment). |
| `--review-only` | On finish, stop at the Review state; never auto-advance to Done. |

Work the whole queue with `/task next --drain` (a session per card, two at a time unless `sessions` says
otherwise; `--here` builds them in this session one after another; stops when the pick lists are
empty, a card halts, or `--max=N` cards — default 5).

### Board flow — `.claude/task-flow.json`
Tell `/task` which lists hold approved work and where cards go. Tracked, so the team shares it:
```json
{
  "pickFrom": ["Fixing", "Approved"],
  "fixLists": ["Fixing"],
  "labelRoutes": [
    { "label": "Bug",     "to": "fix-bug" },
    { "label": "Feature", "to": "add-feature" }
  ],
  "priorityLabels": ["Urgent", "High"],
  "start":    "In Progress",
  "review":   "Testing",
  "done":     null,
  "addTo":    "Backlog",
  "git": {
    "branchFrom":     "origin/main",
    "branch":         "<type>/<slug>",
    "worktree":       "../worktrees/<slug>",
    "prTo":           ["staging", "main"],
    "conflictBranch": "merge/<branch>-into-<target>"
  }
}
```
`next` takes only from `pickFrom`, first non-empty list first, so Backlog cards are never picked.
`/task add <source>` files new cards into `addTo` (Backlog here), so nothing it writes is picked
until a person moves it.
Cards from `fixLists` run as fixes (`/fix-bug`), with the tester's comment as the repro.
`labelRoutes` maps work-type labels to commands, first match wins; area labels (API, Database, …)
are passed along as context, and a card with no matching label is routed by `/do` from its text. `done: null` means the
run stops at `review`; release lists and Done stay with people. `priorityLabels` lets a label jump the
queue: a card carrying the first label goes before one carrying the second, and both before
unlabelled cards, from any pick list. `git` gives every card its own branch cut from `branchFrom`
(in its own worktree when `worktree` is set), opens one PR into each `prTo` target and never merges
them; a conflict with a target is resolved on a `conflictBranch` cut from that target, never on the
card's branch. Without `git`, the run commits wherever the session stands.
`sessionPerCard` (optional, absent = `true`) set to `false` builds the cards of one call in the calling
session, one after another; `sessions` (absent = 2) caps how many card sessions run side by side.
`actions` and `recordKinds` (optional) name every action the product has on the records cards
change and every kind of record they meet; each card's requirement list then answers for all of
them, and `requirements-check.py` refuses one that forgets an action or a kind
([`study-before-build.md`](../templates/snippets/study-before-build.md) § 6).

### Test level and comments — words after the ref
One word at the end of the call sets how much each card is tested on this machine: nothing said
runs the tests the change reaches (stage 2); «جاهز» / `ready` adds lint, format, typecheck and build
(stage 1) and marks the tested commit so CI can skip; «من غير تيست» / `no-test` runs nothing here (tests are
still written); «تيست كامل» / `full` is the full run, never reached unless named. «من غير كومنت» /
`--no-comment` posts no test-steps comment on the card and no PR comment; questions and answers are still posted. The commands come from `.claude/testing.json` — see
[`templates/snippets/test-level.md`](../templates/snippets/test-level.md). Name there, as `envFiles`,
the ignored files the tests need (`"envFiles": ["api/.env"]`): each card's new worktree gets them from
the main checkout before the build starts. Local test results go in
the run's report, never on the card or the PR. Google Drive images on a card are
readable only when shared as "Anyone with the link"; private ones are named in the run's report.

### What goes on the card
Three kinds of comment, and nothing else: the questions (when a brief has any), a one-line answer
under them for each question answered in the chat, and the test steps at the finish. The plan, the
approval, gates, halts, checks, the verdict, commit SHAs and PR links go to the person and to the
card's `brief.md`, which travels on the project's `task-briefs` branch (`task-briefs.py pull` /
`push`), so a second machine or a teammate reads the same brief. Once approved, the brief grows
into the card's task file, tracked in the project on the card's branch: the plan, each step ticked
as it is built, what happened (`templates/snippets/task-file.md`). No comment carries a signature:
`/task` knows its own comments by the ids it records in `brief.md`.

### Status-flow mapping
`/task` resolves your board's status lists/states **by name at runtime**. Example (Trello board):
start → `in progress`, review → `Need Testing`, done → `done`. If your board uses different
names, `/task` matches case-insensitively; rename or tell it which list maps to which.

A move to the review list is gated: `card-record-gate.sh` refuses it, and `gh pr create`, while the
card's run record does not hold. A move by status name is recognised from the `review` name in
`.claude/task-flow.json`; for a move by list id (Trello's `idList`, and every Trello REST move), add `"reviewListId": "<the review list's id>"` to `.claude/task-flow.json`
(`GET /1/boards/<board>/lists`) — without it a list-id move is not recognised.

---

## How `/task` relates to `/do`
- `/do <trello-url>` also routes to `/task` (we wired that) — so either entry works.
- `/task` is the lifecycle/queue command (`next`, attachments, write-back); `/do` is intent→command routing.
- On non-Claude tools, `/task` routes to that tool's own specialist instead of `/do` (see the adapter coverage doc).

---

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `Unknown command: /task` | command not installed | It's a global symlink (`~/.claude/commands/task.md`). Restart the session; if still missing, re-create the symlink to `<repo>/commands/task.md`. |
| **401 / `get_health` 0%** from the MCP | env not loaded into the editor's process → server got empty creds | Relaunch with `set -a; source .env; set +a` first. **`/task` also auto-falls back to the provider REST API** using `.env` creds, so a run still succeeds — it just notes that fallback was used. |
| `/mcp` shows the server disconnected | wrong env-var names, or creds invalid | Verify names against the server README; test creds directly (e.g. `curl "https://api.trello.com/1/members/me?key=$K&token=$T"` → expect `200`). |
| MCP server "setup issues" for github/postgres | those servers wired but their secrets (`GITHUB_TOKEN`/`DATABASE_URL`) missing | Add the secret, or remove the unused server from `.mcp.json`. |
| `/task` halts: "Provider not configured" | no MCP **and** no `.env` creds | Add creds to `.env` + run `detect-mcp.sh --apply`. |
| `Stale install: … — run /setup-project --refresh.` | a piece of the chain is missing or old — among them the delivery pack or `plan-critic`, a routed command that predates the run record, a reviewer without its `refract/findings/v1` clause, a `requirements-check.py` older than record 8 | `/setup-project --refresh`, then run the card again — nothing was moved or built. |
| `Blocked by card-record-gate: …` on `gh pr create` or the move to review | the card's run record does not hold for this session (the `RECORD …` lines say what) | Build through the routed command in this session and close each finding; reviewers from another session → open the PR there. |

---

## Adding a new provider (Asana / Notion / …)
1. Add an adapter block in [`templates/integrations/task-providers.md`](../templates/integrations/task-providers.md) (field map + status verbs + ref detection).
2. Add a detection + config entry in [`scripts/detect-mcp.sh`](../scripts/detect-mcp.sh) (gate on the repo's own `.env` creds).
3. Add a row in [`_task-integration-coverage.md`](../templates/tool-adapters/_task-integration-coverage.md).

The `/task` command itself never changes — it reads providers generically.
