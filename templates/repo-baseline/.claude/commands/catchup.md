---
description: "Says where this branch stands after a `/clear`, a break or a dead session: goal, what is done, what is half-changed, the next action, the traps. `/catchup handoff` writes that note before you stop. Read mode changes nothing. Not for lasting lessons (`/learn-from-task`)."
allowed-tools: [Read, Grep, Glob, Bash, Write]
---

# /catchup [handoff ["<gotcha>"]]

**Everything needed is already recorded, so read it and do not ask.** Ask only when there is neither a note nor any work on the branch.

## Read (the default): a briefing, then stop

It never edits, runs the build or goes on with the work: the user picks the next step from the briefing.

- `.claude/HANDOFF.md`, when there is one, with its age. **Git wins for what changed, the note for why and what is next**; commits newer than the note mean it is partly stale, and you say so.
- The commits since the branch left the default branch, and the real diff of the files in hand, staged and not.
- Every other worktree (`git worktree list`, then its status). One with uncommitted work is a session or an agent that stopped half-way: name it with its file count, and never remove it unread ([`agent-fanout.md`](../templates/snippets/agent-fanout.md) § Recovering).
- `ai/status.md` § Recent Changes.

Say what it means; do not paste the log.

```
/catchup — <branch> (<N> commits ahead of <default>, <M> files dirty)
Goal:        <from the note, or inferred from commits and diff: say which>
Status:      in-flight | blocked | ready-to-ship   (note: <age> | none, read from git)
Done:        <what> (<sha or test>)
In flight:   <file>: <what is half-changed>
Elsewhere:   <worktree>: <N files uncommitted>
Next:        <the one most useful action, with its command when there is one>
Gotchas:     <from the note>
```

No note but there is work → suggest `/catchup handoff` for next time.

## `/catchup handoff`: write the note

It writes one file, `.claude/HANDOFF.md`, over the last one: this branch's present task, not a log. It is gitignored and never committed. Goal, next and gotchas come from the conversation (with the words given in quotes); done and files from git and what was proved in this session.

```markdown
# Handoff — <branch>  (<YYYY-MM-DD HH:mm>)

Goal:      <one line>
Status:    in-flight | blocked | ready-to-ship
Done:      <finished and proved>
Next:      <the single next action>
Gotchas:   <"tried X, broke Y, use Z">
Files:     <the 2 to 5 in play>
```
