#!/usr/bin/env bash
# PreToolUse hook (Bash · mcp__.*) — a card's PR is not opened, and the card is not moved to the
# review list, while its run record does not hold.
# Exit 2 = block (Claude sees the stderr reason). Exit 0 = allow.
#
# WHY A HOOK. `/task` Phase 6 runs the closure check (requirements-check.py) itself, so the session
# whose work is judged also chooses where the check reads Claude Code's transcripts from: a session
# that writes the three files a stamp rests on into a folder of its own, and points
# CLAUDE_CONFIG_DIR there, passes. This hook runs the same check with what only Claude Code writes —
# the hook input's `session_id` and `transcript_path` — and without CLAUDE_CONFIG_DIR from the
# environment: every reviewer stamp must come from THIS session's own `subagents/` folder, under the
# config root its transcript lies in.
#
# WHEN.
#   - a PR opened: `gh pr create` / `gh pr new` run as a command in a Bash command line — gh where a
#     command can start (the start, after a separator, assignments or a prefix word such as env, sudo,
#     xargs, `bash -c`, eval), never gh named as text in a message, an echo or a grep pattern (a quoted
#     string holding whitespace, or a heredoc that is a message or is read by no shell, is text
#     unless `bash -c` / `eval` or a call in it runs it) — in any form an ordinary shell command takes: gh by any path (`/opt/homebrew/bin/gh`), escaped (`\gh`), through a variable
#     (`$GH`), inside `bash -c "…"` / `$(…)` / backticks, `-R`/`--repo` before or after `pr`, any
#     whitespace, a `\` line continuation, quoted or escaped words (`gh "pr" create`, `cr\eate`: the
#     command is matched with `\`+newline joined and every quote and backslash removed); `gh api
#     …/pulls` sending fields (`-f head=x`, `-fhead=x`) or `-X POST`; a GraphQL `createPullRequest`
#     (`gh api graphql`, curl); curl POSTing to api.github.com/repos/…/pulls; or a GitHub MCP tool
#     whose name holds `create_pull_request`. Where the call names its head (`--head`, `-f head=…`,
#     `"head": "…"`, `headRefName`) it is read from the command as written; otherwise — no head, or
#     a `--head` only the flattened command shows (`--head \`+newline, a tab, `"--head"`, `--he\ad`) —
#     the branch cannot be read (§ WHICH CARD, "name --head literally");
#     NOT CAUGHT, by design: deliberate evasion — a shell function or alias wrapping gh, a script
#     file, a python / node subprocess, an API call assembled at run time. The gate holds an honest
#     session to the card's record; it is not a sandbox, and does not chase those;
#   - a Trello REST move to the review list from Bash — `…/1/cards/<id>?idList=<reviewListId>` (query,
#     `-d`, JSON body) or `…/1/cards/<id>/idList?value=<reviewListId>`;
#   - a tracker MCP call (`mcp__…`) whose tool_input carries `idList` / `listId` equal to
#     `reviewListId`, or `status` / `state` / `transition` / `transitionName` / `listName` equal to the
#     `review` list name (case-insensitive) — both read from `.claude/task-flow.json`. No
#     `reviewListId` → a list-id move is not recognised (the name → id lookup is the tracker's).
# WHICH CARD. A record folder in the main checkout's `ops-local/refine/<card-key>/`.
#   - A PR: the folder whose brief.md says `branch: <b>`, b being the `--head`/`-H` (or the MCP call's
#     `head`), else the branch checked out where the command runs — the directory of the LAST `cd
#     <dir>` before `gh pr`, else the payload `cwd`. A `$v` / `${v}` in either is read from a `v=<literal>`
#     (or `export v=`) earlier in the same command, so the owner's `export PATH=…; cd "$WT" || exit 1;
#     b=feat/x; git push …; gh pr create --head $b` is gated. A branch no brief names — a docs PR, a
#     merge/conflict branch — is not a card: allowed. A head that is partly literal
#     (`merge/main-into-staging-$S`, `${rest%%:*}` after a literal) is a pattern — each unknown part
#     `*` — and only the checked-out cards whose branch matches it are checked. The head is read as one shell word: `"f""eat/x"` and
#     `feat/x\y` are what the shell passes. When nothing names the branch at
#     all, every card whose branch is checked out in a worktree must hold, or the PR is refused with
#     "name --head literally". A `cd` into a directory that is no repository (`cd /tmp && gh -R …`)
#     falls back to the payload cwd's repository.
#   - A move: the folder named by an IDENTIFYING field of the call only — the REST URL's card id, or the
#     MCP call's cardId / idCard / card_id / id / shortLink / issueKey / issueId / key / task_id / taskId
#     / number — equal to the folder name or to a value on the brief's `card-id:` header line. Never a
#     destination field (a list name appears in many briefs' headers). No folder → allowed (a move
#     carries no title or body to tell a card from another list's).
#   - A card that is no longer in progress here is no candidate, whichever way it was found: its branch
#     checked out in no worktree, or already merged into `git.branchFrom` (default origin/main) — a
#     shipped card keeps its brief.
# A CARD WITH ONE FILE. The card's branch, checked out in a worktree, holds a file in the `taskFile` folder with a
#     `## Done when` section and that `Branch:`: `card-file.py check` alone decides, and nothing below is read. The
#     run record is the full path's (`/task … --path=full`) and of cards opened before 2026-12-24. A branch that
#     brings code and adds one file there with no `Branch:` or no `## Done when` is held the same way: the less a
#     card's file said, the less was asked of it.
# SEVERAL CARDS JOINED. A `merge/<slug>-into-<target>` branch that brings two card files or more is a batch:
#     `join-cards.py check` decides (its joined test passed on this content, every pair read, the target in).
# A CARD WITH NO FOLDER. Only the PR's branch, or a card reference at the very start of its title, makes
# it a card's PR — never its body: a release PR lists several cards, a fix links the card it follows
# up, and prose holds `UTF-8` and `#12`. A branch (the head, else the checked-out branch) or a title
# prefix (`[KEY-1] …`, `(KEY-1) …`, `KEY-1: …`, `feat(KEY-1): …`; `--title`/`-t`, or the MCP call's
# `title`) naming a card of the configured provider (`provider` in .claude/task-flow.json; none → any
# tracker URL or `trello:`/`jira:`/`linear:`/`clickup:`/`gh:` prefix, never a bare key) is that card's
# PR: the folder whose name or `card-id:` holds the reference is checked, and no folder at all is
# refused — a card built without /task never reaches a PR unchecked. Refs (task-providers.md): a
# trello.com/c/<shortLink>, …/browse/KEY-1, linear.app/…/issue/KEY-1, github.com/…/issues/<n>,
# app.clickup.com/t/<id> URL; with `provider` jira or linear a bare KEY-1 (a GitHub `#<n>` is never
# read: it is how a PR cites an issue it does not close). A PR naming no card is not a card's: allowed.
# WHAT IS CHECKED, each from the main checkout's copy (else the global one) — never the card
# worktree's, which the builder can edit — every one exit 0 or the PR / the move is refused.
# ONE BUDGET, AND RUNNING OUT REFUSES. Every check, and every card a PR may be, shares one wall-clock
# budget counted from the hook's start: REFRACT_CARD_GATE_TIMEOUT (default 240 s, at most 280 s),
# below the 300 s `timeout` its wiring in settings.json sets. Claude Code kills a hook at that
# timeout and a killed PreToolUse hook does not block, so the hook must answer first: a check still
# running at the deadline is killed with its whole process group, one not started by then is not
# started, and a watchdog refuses whatever else is still running — each says so and refuses.
#   1. the run record, requirements-check.py --record-only, in the worktree that has the card's branch
#      checked out, against the merge-base with `git.branchFrom` (default origin/main). A copy older
#      than record 8 (no --session) → block: stale install;
#   2. the list: the project's `closureCheck` (task-flow.json, `<key>` → the card's key, `<worktree>` → the
#      worktree of its branch, run in the main checkout) when it names one, else the same requirements-check.py run without --record-only, so
#      the list in the record folder is read too (`--required` when brief.md says `requirements: list`);
#   3. the task file (`taskFile`, default ai/tasks/<key>.md, in the card worktree):
#      `task-file.py check <file> --stage=close --record=<folder>`; no task file refuses;
#   4. gate-check: a FAIL recorded in the card worktree's .claude/evidence/<HEAD>/ by a check not in
#      shadow mode, or G0 (the acceptance lock) FAILing in any mode — recorded, or run now
#      (`gate-check.py --local --only=G0 --no-evidence`, cheap: hashes, no tests). /task Phase 5 moves
#      no card on a FAIL; this is what holds a session that skips it.
# Only the CURRENT build's stamps are held to this session (an earlier build — a card back from QA —
# was reviewed in its own session). A card whose current build ran in another session is refused, and
# the message names that session (brief.md `session:`): the PR and the move belong there, or the
# reviewers run again here (`claude attach <id>` takes a background session's short id or name).
# Opt out per project: create .claude/.no-card-record-gate

set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}

[ -f ".claude/.no-card-record-gate" ] && exit 0
payload=$(cat)
# Fast path: no python for a command that opens no PR and moves no card. Matched with every quote and
# backslash removed, so `gh pr cr\eate`, `gh "pr" create` and a JSON `\t` still reach python.
# By tr: bash 3.2 (macOS) takes seconds to do it itself on a 15 KB command, and minutes on a longer one.
flat=$(printf '%s' "$payload" | LC_ALL=C tr -d "\\\\\"'")
case "$flat" in
  *pr*create*|*pr*new*|*pulls*|*createPullRequest*|*mcp__*|*api.trello.com*) ;;
  *) exit 0 ;;
esac
# With the gate gone: is this command, or this call, opening a pull request? Only that is refused then.
opens_pr() {
  printf '%s' "$flat" | grep -iE 'gh[^;&|]*[^[:alpha:]]pr([^[:alpha:]]|t)[^;&|]*(create|new)|create_pull_request|/pulls|createPullRequest' >/dev/null
}
# On Windows Python reads files in the machine's own encoding unless told, and `python3` may be the shop's
# stub, which runs nothing: the real one is `python`.
export PYTHONUTF8=1
PY=python3
"$PY" -c "" >/dev/null 2>&1 || PY=python
if ! "$PY" -c "import sys; sys.exit(sys.version_info[0] != 3)" >/dev/null 2>&1; then
  opens_pr || exit 0
  echo "Blocked by card-record-gate: python3 is missing, so the card's run record cannot be checked before its PR opens." >&2
  exit 2
fi

gate="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/card-record-gate.py"
# Python ends with 2 on a file that is not there, which is also this gate's "refused".
code=127
[ ! -f "$gate" ] || { printf '%s' "$payload" | "$PY" "$gate"; code=$?; }
case "$code" in 0 | 2) exit "$code" ;; esac
# Any other end is the gate's own failure. Passed over, the gate would be gone and nobody told.
opens_pr || exit 0
echo "Blocked by card-record-gate: the gate itself broke (exit $code; its error is above, 127: $gate is missing), so nothing checked this card. Run \`card-file.py check <its file>\` and tell the person what broke." >&2
exit 2
