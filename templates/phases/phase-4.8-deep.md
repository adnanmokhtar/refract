---
phase: 4
sub-phase: "4.8-DEEP"
name: re-sync-tool-adapters
applies-to-modes: [REFINE]
inputs: [updated source artifacts, enabled adapters list]
outputs: [each adapter's native folder re-translated; gap-disclosure refreshed]
exit-criteria: every changed file has a row for every selected tool
imported-by: templates/phases/phase-4-apply.md
---

# 4.8-DEEP: bring the other tools up to date (REFINE)

Other tools hold translated copies of `.claude/` and `ai/`. Write again only what 4.6-DEEP and 4.7-DEEP changed. In the other modes this is the adapter sync of Phase 5.

1. **Changed files**: the `ANCHOR-DEEP`, `NEW-FILE` and `MARKERS-INJECTED` rows, and each rewrite between markers, in the REFINE section of `.claude/_phase-4-6-decisions.md`. None: log `SKIPPED-NO-CHANGES` and go to Phase 5.
2. **Tools**: the adapters in `.claude/codebase-profile.md`. `claude-code` reads `.claude/` itself: `NO-OP`.
3. **Which file each one becomes**: that tool's `templates/tool-adapters/<tool>/adapter.md`, found through `templates/tool-adapters/_registry.md`. Never from memory.
4. **Sync**: `~/.claude/scripts/apply-adapter-sync.sh "$TARGET_REPO"`, read its `REFRESH` rows, then with `--apply`. Then write its `MISSING-AUTHOR` rows, `AGENTS.md` first: `commands/setup-project-adapters.md` § 3.
5. A `NEW-FILE` also changes each list of commands, agents or skills a tool keeps: `INDEX-REFRESHED`.
6. A file people may edit is written only between its generated markers. Bytes outside change: restore it, `ROLLBACK-MARKER-DRIFT`, and name it in the report.
7. In a workspace, do this in each member. The root keeps its thin files.

At most `--max-subagents` helpers at one time, one tool each.

**Log** in `.claude/_phase-4-8-decisions.md`, one row for each changed file and tool. A missing row stops Phase 5: a silent skip looks like a crash.

| Adapter | Output file | Action | Triggered by | Notes |
|---|---|---|---|---|
| cursor | `<from its adapter.md>` | RE-TRANSLATED | `.claude/rules/database.md` ANCHOR-DEEP | |

Actions: `RE-TRANSLATED`, `INDEX-REFRESHED`, `NO-OP`, `MARKERS-INJECTED`, `ROLLBACK-MARKER-DRIFT`, `SKIPPED-NO-CHANGES`. When to use each: `apply-pack-adaptation` `references/refine-and-adapters.md` § ADAPTER-SYNC.
