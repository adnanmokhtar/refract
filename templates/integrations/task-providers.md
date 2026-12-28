---
artifact: task-providers
purpose: "The provider-neutral TaskSpec and one adapter per task provider: field map, status verbs, reference detection. Consumed by /task."
imported-by: commands/task.md (Phase 1 resolve + Phase 5 write-back).
---

# Task providers — one command, swappable backends

`/task` knows only the **TaskSpec** below; an adapter turns a provider's card into it and writes the status back. Each repo names its provider and keys in its own `.env`
(`scripts/detect-mcp.sh`). The provider comes from the reference's URL host, an explicit `provider:` prefix, or, for a bare reference or `next`, the one task provider in
`.mcp.json`.

## Canonical TaskSpec (provider-neutral)

Every adapter MUST map onto exactly this shape; later phases read ONLY this, never raw provider fields.

```yaml
TaskSpec:
  provider:   trello | jira | linear | github | clickup   # which adapter produced this
  id:         <stable internal id>               # for API calls
  key:        <human ref>                        # PROJ-123 / card shortLink / #42
  url:        <permalink>                         # for the write-back comment
  title:      <string>
  description: <markdown>                         # body, ADF/HTML converted to md
  acceptanceCriteria: [<string>, ...]            # parsed (see "AC parsing" below)
  subtasks:   [{ text: <string>, done: <bool> }] # checklist / sub-issues / task-list
  attachments: [{ name, url, mime, localPath }]  # downloaded in Phase 3
  labels:     [<string>, ...]
  comments:   [{ id, author, date, text, own: <bool> }] # oldest first; own = posted by /task: its id is in brief.md's `posted:` line (older ones end with a `Ref:` line or the line `— /task`)
  priority:   <string|null>
  assignee:   <string|null>
  members:    [<account id>, ...]               # every person on the card / issue — what `onlyMembers` reads
  status:     <current provider status name>
  statusFlow: { start, review, done }            # provider status names to transition to
```

### AC parsing (every provider)
The first of these that exists:
1. A dedicated AC field (Jira custom field / explicit "Acceptance Criteria" heading).
2. A markdown section headed `## Acceptance Criteria` / `AC:` / `Definition of Done`.
3. The checklist / task-list items, if no AC section exists (each item = one criterion).
If none found → `acceptanceCriteria: []` and Phase 6 falls back to "title intent satisfied".

## Adapters

Each declares **ref**, **fetch**, **me**, **field map**, **status verbs** and **create** (used by `/task add`, and by `/analyze-task` and `/expand-task` with `--to-board`).

**Every comment verb returns the new comment's id** (Trello: the action's `id`; Jira, Linear,
GitHub, ClickUp: the comment's `id`). `/task` writes it to the `posted:` line of the card's `brief.md`: its own
comments go out under a person's account with no signature, so the id is the only way to tell them (`/task` § *Board comments*).

**Lists on every provider.** `task-flow.json`'s `pickFrom`, `fixLists`, `waitIn`, `addTo`,
`start`, `review` and `done` name a Trello list, a Jira status, a Linear state, a ClickUp status,
or a GitHub label. `next`, `refine` and the moves read and write that same field on each provider
(Jira: transition to the status; Linear: `stateId`; ClickUp: `status`; GitHub: add the label and
remove the previous flow label). With no `task-flow.json`, each adapter's own `next` below applies,
and `refine` reads the same cards `next` would. Find the MCP's real tool names at runtime with ToolSearch; those below are the expected shape.

**Whose card it is (`onlyMembers`).** Each adapter names a **me** call (whose token this is) and the field that
holds a card's members. `/task` calls **me** once per run
when `task-flow.json` sets `"onlyMembers": "me"`, and compares ids, never display names: a card is
taken by `next`, `--drain` and `refine` only when its members are exactly that one account. Any
other card is skipped and listed as skipped (`/task` § *Board flow*).

### trello — `@delorenj/mcp-server-trello`
- **ref**: `trello.com/c/<shortLink>` URL · `trello:<id>` · bare card id · `next` (top card of the first non-empty `pickFrom` list in `.claude/task-flow.json`, after any card carrying a `priorityLabels` label — the card's `labels[].name`, ranked by that list; without that file, the "To Do"/leftmost list on `TRELLO_BOARD_ID`).
- **fetch**: `get_card` / `get_card_by_id`; `get_checklists`; card `attachments`; card comments (`get_card_comments`, or REST `/cards/<id>/actions?filter=commentCard` — the card object does not carry them); `get_lists` (to resolve status-flow list ids).
- **me**: REST `GET /1/members/me?fields=id,username` (or the MCP's member lookup) → `id`; a card's `idMembers[]` are its members (`GET /1/cards/<id>?fields=idMembers`, or `GET /1/lists/<id>/cards?fields=name,idMembers,labels,pos` for a whole pick list in one call).
- **field map**: `name`→title · `desc`→description · checklist items→subtasks · `attachments[]`→attachments · `labels[].name`→labels · `idMembers[]`→members · comment actions (`id`, `memberCreator.fullName`, `date`, `data.text`)→comments · list name of `idList`→status.
- **status verbs**: move card via `update_card { idList }` — `start`=In Progress, `review`=Review/QA, `done`=Done; `add_comment_to_card` for the write-back; tick checklist item via `update_checkitem` as each subtask completes.
- **create**: `add_card_to_list { listId, name, description, labels }`, or REST `POST /1/cards` with `idList`, `name`, `desc` and `idLabels` (label ids from `GET /1/boards/<board>/labels`; never create a label).

### jira — `@aashari/mcp-server-atlassian-jira`
- **ref**: `.../browse/PROJ-123` URL · `PROJ-123` · `jira:PROJ-123` · `next` (top of JQL `assignee = currentUser() AND statusCategory != Done ORDER BY priority DESC`).
- **fetch**: `get_issue` (expand subtasks, attachments, comments).
- **me**: `GET /rest/api/3/myself` → `accountId`; the members are `assignee.accountId` (Jira has one assignee).
- **field map**: `summary`→title · `description` (ADF→markdown)→description · `subtasks[]`→subtasks · `attachment[]`→attachments · `labels[]`→labels · `priority.name`→priority · `assignee.displayName`→assignee · `status.name`→status · comments (`id`, `author.displayName`, `created`, `body`)→comments.
- **status verbs**: `transition_issue` through the board workflow — `start`=In Progress, `review`=In Review, `done`=Done; `add_comment` for the write-back. (Transition names vary per board — read available transitions first, match case-insensitively.)
- **create**: `create_issue { project, issuetype, summary, description, labels }` — the issue type is the project's own name for a story or a bug (read `GET /rest/api/3/issue/createmeta` first); then transition it to the `addTo` status when that is not the project's initial status.

### linear — `@tacticlaunch/mcp-linear`
- **ref**: `linear.app/<team>/issue/ABC-123` URL · `ABC-123` · `linear:ABC-123` · `next` (assigned, state ≠ Done/Canceled, ordered by priority).
- **fetch**: `get_issue` (with sub-issues, attachments, comments).
- **me**: GraphQL `{ viewer { id } }`; the members are `assignee.id` and the issue's `subscribers` are not members.
- **field map**: `title`→title · `description`→description · sub-issues→subtasks · `attachments[]`→attachments · `labels[].name`→labels · `priority`→priority · `assignee.name`→assignee · `state.name`→status · comments (`id`, `user.name`, `createdAt`, `body`)→comments.
- **status verbs**: `update_issue { stateId }` — `start`=In Progress, `review`=In Review, `done`=Done; `create_comment` for the write-back.
- **create**: `create_issue { teamId, title, description, labelIds, stateId }` — the state is the `addTo` state.

### github — `ghcr.io/github/github-mcp-server` (already universal in detect-mcp.sh)
- **ref**: `github.com/<owner>/<repo>/issues/<n>` URL · `#<n>` (current repo) · `gh:<owner>/<repo>#<n>` · `next` (open issues `assignee=@me`, ordered by milestone then priority label).
- **fetch**: `get_issue`; `list_issue_comments`.
- **me**: `GET /user` (`gh api user`) → `login`; the members are `assignees[].login`.
- **field map**: `title`→title · `body`→description · markdown task-list `- [ ]`→subtasks · image/file links in body→attachments · `labels[].name`→labels · milestone/`priority:*` label→priority · `assignee.login`→assignee · `state`→status · comments (`id`, `user.login`, `created_at`, `body`)→comments.
- **status verbs**: `add_labels` (`in-progress`, then `needs-review`) — GitHub has no In-Progress state, so labels stand in; `add_issue_comment` for the write-back; `update_issue { state: closed }` on `done`.
- **create**: `create_issue { title, body, labels }`, or `gh issue create --title … --body-file … --label …` — `labels` includes the `addTo` label.

### clickup — REST API v2 first · official MCP `https://mcp.clickup.com/mcp` optional
- **channel**: REST over `CLICKUP_API_TOKEN` (a personal token, `pk_…`, sent as `Authorization: <token>`), base `https://api.clickup.com/api/v2`. **REST is the primary channel here, not the fallback**: the official MCP signs in by OAuth only (an interactive `/mcp` step, no token) and is capped per day by plan — 100 calls/day on Free, 300 on Unlimited — which one drain can spend. Use the MCP only when no token is set. REST allows 100 requests/min per token on the lower plans.
- **ref**: `app.clickup.com/t/<task_id>` URL · `app.clickup.com/t/<team_id>/<CUSTOM-ID>` URL · `clickup:<task_id>` · `clickup:<CUSTOM-ID>` (a custom id needs `?custom_task_ids=true&team_id=$CLICKUP_TEAM_ID` on every task call). A bare `ABC-123` stays Jira/Linear's shape: a custom id needs the `clickup:` prefix unless `task-flow.json` names `"provider": "clickup"`. `next` → the tasks of `CLICKUP_LIST_ID` whose **status** is in `pickFrom` — ClickUp's board columns are statuses, not lists: `GET /list/{list_id}/task?statuses[]=<s>&subtasks=true`, 100 a page, `page` from 0 until `last_page`. The API cannot sort by priority, so rank on the client.
- **priority**: ClickUp has a native priority field — 1 urgent, 2 high, 3 normal, 4 low, null none — and it cannot be renamed. `priorityLabels` matches the priority's name as well as tags, so `"priorityLabels": ["urgent", "high"]` ranks by the native field with no tags at all; an unset priority ranks last.
- **fetch**: `GET /task/{id}?include_markdown_description=true&include_subtasks=true` (checklists, attachments, tags, priority, status, custom fields in one call); comments `GET /task/{id}/comment` — the newest 25 only: page back with `start` + `start_id` (the oldest comment's `date` and `id`) until a page comes back empty, then reverse to oldest first. Attachment `url`s download with the same token header.
- **me**: `GET /user` → `user.id`; the members are `assignees[].id`.
- **field map**: `name`→title · `markdown_description` (else `description`)→description · `checklists[].items[]` (`name`, `resolved`) and child tasks→subtasks · `attachments[]` (`title`, `url`)→attachments · `tags[].name`→labels (what `labelRoutes` match) · `priority.priority`→priority · `assignees[0].username`→assignee · `status.status`→status · comments (`id`, `user.username`, `date` in epoch ms, `comment_text`)→comments.
- **status verbs**: `PUT /task/{id}` `{"status": "<name>"}` — status names are the list's own (`GET /list/{list_id}` → `statuses[]`), matched case-insensitively; `POST /task/{id}/comment` `{"comment_text": "…", "notify_all": false}` for the write-back; tick a checklist item with `PUT /checklist/{checklist_id}/checklist_item/{item_id}` `{"resolved": true}`.
- **create**: `POST /list/{list_id}/task` `{"name", "markdown_content", "tags", "priority", "status"}` — `status` is the `addTo` status; tags must already exist in the space.
- **env**: `CLICKUP_API_TOKEN` (required) · `CLICKUP_LIST_ID` (for `next`) · `CLICKUP_TEAM_ID` (custom ids only).
- Written from ClickUp's API reference (2026-11); not yet run against a real workspace — the first real run checks each field name above and corrects this block.

## Adding a new provider (Asana, Notion, Azure Boards, …)
1. A `### <id> — <package>` block above with the same parts.
2. A detection and config block in `scripts/detect-mcp.sh`, gated on the repo's own `.env` keys like the others; check the key names against the server's README.

`commands/task.md` needs no edit.
