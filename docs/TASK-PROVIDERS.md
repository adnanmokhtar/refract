# Connecting `/task` to your board

`/task` takes one card from Trello, Jira, Linear, ClickUp or GitHub, builds it, opens its pull request and writes its status back. This page connects a repository to its board. What the command does: [`commands/task.md`](../commands/task.md).

Each repository has its own board and its own keys.

| Provider | Server | Names in `.env` |
|---|---|---|
| Trello | `@delorenj/mcp-server-trello` | `TRELLO_API_KEY`, `TRELLO_TOKEN`, `TRELLO_BOARD_ID` |
| Jira | `@aashari/mcp-server-atlassian-jira` | `ATLASSIAN_SITE_NAME`, `ATLASSIAN_USER_EMAIL`, `ATLASSIAN_API_TOKEN` |
| Linear | `@tacticlaunch/mcp-linear` | `LINEAR_API_KEY` |
| ClickUp | none needed: its REST API | `CLICKUP_API_TOKEN`, `CLICKUP_LIST_ID`, `CLICKUP_TEAM_ID` (only for custom ids) |
| GitHub Issues | `ghcr.io/github/github-mcp-server` | `GITHUB_TOKEN` |

Check the names against the server's own page before you rely on them.

---

## Set it up (once per repository)

### 1. Get the keys

- **Trello:** create a Power-Up at <https://trello.com/power-ups/admin> and copy its API key. For the token, open `https://trello.com/1/authorize?expiration=never&scope=read,write&response_type=token&key=YOUR_API_KEY`, press Allow and copy it. For the board id, open the board, add `.json` to its address and copy the first `"id"`.
- **Jira:** a token from <https://id.atlassian.com/manage-profile/security/api-tokens>, your site (`yourco.atlassian.net`) and your account's email.
- **Linear:** Settings, API, personal API key.
- **ClickUp:** avatar, Settings, Apps, API Token. The list id is the number in the list's address (`…/l/li/<list_id>`); the team id is the first number in any `app.clickup.com/<team_id>/…` address. Its lists are statuses: use status names in the board file below.
- **GitHub:** a personal token with the `repo` scope.

### 2. Put them in `.env`

```bash
TRELLO_API_KEY=...
TRELLO_TOKEN=...
TRELLO_BOARD_ID=...
```

`git check-ignore .env` must print `.env`. If it prints nothing, the file would be committed.

### 3. Connect the server

```bash
scripts/detect-mcp.sh /path/to/your/repo --apply
```

It adds the servers whose keys it finds to `.mcp.json`, as `${VAR}` references: no secret is written there. Without `--apply` it only writes a report.

For Cursor use the same block in `.cursor/mcp.json`. For OpenCode use `opencode.json`, with `"{env:VAR}"` references.

### 4. Start your editor with the keys loaded

It reads `${TRELLO_…}` from the shell it was started in, not from `.env`:

```bash
cd /path/to/your/repo
set -a; source .env; set +a
claude            # or your editor, from this same shell
```

If you forget, the server answers 401 and `/task` uses the provider's REST API with the keys in `.env`.

---

## Describe your board: `.claude/task-flow.json`

The file is tracked, so the whole team shares it.

```json
{
  "pickFrom": ["Fixing", "Approved"],
  "fixLists": ["Fixing"],
  "labelRoutes": [
    { "label": "Bug",     "to": "fix-bug" },
    { "label": "Feature", "to": "add-feature" }
  ],
  "priorityLabels": ["Urgent", "High"],
  "start":  "In Progress",
  "review": "Testing",
  "done":   null,
  "waitIn": "On Hold",
  "addTo":  "Backlog",
  "git": {
    "branchFrom": "origin/main",
    "branch":     "<type>/<slug>",
    "worktree":   "../worktrees/<slug>",
    "prTo":       ["staging", "main"]
  }
}
```

| Key | Meaning |
|---|---|
| `pickFrom` | the lists `next` may take from, the first one first. No other list is touched |
| `fixLists` | lists the tester sends cards back to. The tester's last comment is the bug |
| `labelRoutes` | which command a label means; the first match wins |
| `priorityLabels` | these labels go first, from any pick list |
| `onlyMembers` | `"me"`: only the cards of the account the key belongs to |
| `start`, `review`, `done` | where a card goes. `done: null` means a person moves it to Done |
| `waitIn` | where a card with open questions waits |
| `addTo` | where `/task add` puts new cards |
| `git` | the branch, the worktree and the pull requests of each card. `/task` never merges them |
| `taskFile` | where a card's file lives (default `ai/tasks/<key>.md`) |
| `cases` | the project's own cases a medium or large plan must answer, beside the thirteen of `/task` (`["each merchant kind"]`) |
| `sessionPerCard`, `sessions` | one session for each card when a call builds several (default yes), and how many at once (default 2) |
| `askPolicy` | when a run stops to ask you: [`ask-policy.md`](../templates/snippets/ask-policy.md) |
| `reviewListId` | the review list's id. Without it the card gate cannot recognise a move made by list id, which is how Trello moves cards |

Names match whatever their capital letters. The other keys are in [`task-full.md`](../templates/snippets/task-full.md) § *Board flow*.

---

## Use it

```bash
/task https://trello.com/c/NBswBsfN    # one card
/task PROJ-128                         # by its key
/task next                             # the top card of the pick lists
/task refine                           # study every waiting card; no code
/task plan PROJ-123                    # write its plan and stop
/task next --drain                     # the whole queue, five cards at most
/task add ai/plans/checkout.md         # new cards from a file
/task status                           # where everything stands
```

| Flag | Effect |
|---|---|
| `--max=N` | how many cards a drain builds |
| `--from=<list>` | only these lists, this time |
| `--here`, `--sessions` | several cards in this session, or one session each |
| `--to=<command>` | choose the command yourself |
| `--prompt-only` | print the card as a prompt and stop |
| `--no-writeback` | leave the card alone |
| `--review-only` | stop at review even when `done` is set |
| `--path=full` | every stage and the whole set of reviewers |

Words at the end of the call: `ready` («جاهز»), `no-test` («من غير تيست») or `full` («تيست كامل») set how much is tested here ([`test-level.md`](../templates/snippets/test-level.md)). `--no-comment` («من غير كومنت») posts no test steps.

**On the card** go only the questions, the answers given in the chat, and how to test. The plan, the checks and the commits stay in the card's file.

---

## When it does not work

| You see | Do |
|---|---|
| `Unknown command: /task` | restart the session; then `./scripts/sync-to-global.sh --apply` |
| 401, or the server is not connected | start the editor with the keys loaded (step 4) |
| Still 401 | test the keys: `curl "https://api.trello.com/1/members/me?key=$K&token=$T"` should answer 200 |
| It stops: no provider configured | there is no server and there are no keys: do steps 2 and 3 |
| `Stale install: …` | `/setup-project --refresh`, then run the card again. Nothing was moved |
| `Blocked by card-record-gate: …` | the card's file is not complete. The lines after it say what is missing |
| A list name is refused | it is not on the board; the message prints the names that are |
| A picture on Google Drive is not read | share it as "anyone with the link" |

---

## Add a provider

1. Its fields and moves in [`task-providers.md`](../templates/integrations/task-providers.md).
2. Its keys in [`detect-mcp.sh`](../scripts/detect-mcp.sh).
3. A row in [`_task-integration-coverage.md`](../templates/tool-adapters/_task-integration-coverage.md).

`/task` itself does not change.
