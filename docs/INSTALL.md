# Installing Refract

Three routes. They are layers, not rivals.

| Route | Type | You get | You do not get |
|---|---|---|---|
| 1. Plugin | `/plugin install refract@refract` | the global commands inside Claude Code, named `/refract:…` | other tools; the files the commands read |
| 2. Sync | `./scripts/sync-to-global.sh --apply` | the same commands with their plain names, in Claude Code, Gemini CLI, OpenCode, Kimi, Qwen and Codex, with `templates/` and `scripts/` under `~/.claude/` | anything inside a repository |
| 3. Project | `/setup-project` | packs, agents, rules, hooks and tool files in one repository | a global install: it needs route 2 first |

- Only want to look → route 1.
- Want to use it → route 2, then route 3 in each repository.
- Use more than one AI tool → route 2.

---

## Route 1: the plugin

```
/plugin marketplace add adnanmokhtar/refract
/plugin install refract@refract
```

From a shell: `claude plugin marketplace add adnanmokhtar/refract`, then `claude plugin install refract@refract`.

- **Claude Code only**, and the names keep their prefix: `/refract:audit`, not `/audit`.
- **The commands will not find their files.** They read `templates/…` and `~/.claude/scripts/…`, and the plugin creates neither. Light commands such as `/refract:refine-prompt` can be tried; `/refract:setup-project` and the other long ones need route 2.
- It writes `extraKnownMarketplaces` and `enabledPlugins` in `~/.claude/settings.json`, and its copy under `~/.claude/plugins/`.
- **Update:** `/plugin marketplace update refract`, then `/plugin update refract@refract`, then restart. You get a change when the plugin's version number moves.
- **Remove:** in `/plugin`, remove `refract@refract`, then the marketplace `refract`.

---

## Route 2: clone and sync (the real install)

```bash
# Clone somewhere stable, NOT at ~/.claude/
git clone https://github.com/adnanmokhtar/refract.git ~/Workspace/Projects/refract
cd ~/Workspace/Projects/refract

./scripts/sync-to-global.sh            # shows what would change; writes nothing
./scripts/sync-to-global.sh --apply    # does it
./scripts/verify-sync.sh               # checks it
```

Needs `bash`, `git`, `python3` (the checks, the generators and several guards run on it) and, better with than without, `jq`. Works on macOS, Linux and Windows. On Windows: Git for Windows (its Git Bash runs the hooks), Python 3.11 or later from python.org, `jq`, and Developer Mode on (Settings > System > For developers), so that links can be made; WSL works as Linux does.

- It finds the AI tools you have. Claude Code gets links, so an edit in the clone works at once. The others get copies: run `--apply` again after a change.
- Cursor, Windsurf, Cline, Continue, Copilot and Aider have no global commands. Route 3 sets them up in each project.
- It never touches `~/.claude/settings.json` or `settings.local.json`.
- `--force` replaces old real files. `--unlink` removes what Refract owns and nothing else.
- With route 1 as well, you have two copies that can drift apart. Keep one.

---

## Route 3: each repository

```
/setup-project
/setup-project "Multi-tenant SaaS: API, admin and storefront, with Stripe"
```

It reads the repository, shows a plan, waits for your OK, then writes `CLAUDE.md`, `.claude/`, `ai/` and the files of your other tools. The modes and flags: [the cheat sheet](setup-project-cheatsheet.md).

- **It does not change your source code.**
- **It does not update itself.** A newer Refract changes nothing in a project until you run `/setup-project --refresh`.
- **It does not merge hooks into a `settings.json` you edited.** They arrive as `.claude/_proposed-settings-hooks.diff`; `git apply` adds them.
- **It turns on Claude Code's shell sandbox** and a list of refused commands: [what they allow](../README.md#the-sandbox-and-the-refused-commands).
- **It installs hooks that can refuse** an edit, a command, a stop or a pull request, in every git worktree too. The list, and how to turn each one off: [the guards](../README.md#the-guards-that-install-with-it).
- **To undo it,** use git. On a project that had no setup before, delete `.claude/`, `ai/` and `CLAUDE.md`, and the files of your other tools.

Later: `/setup-project-health` shows what is stale and changes nothing. `/setup-project-adapters` writes for a tool you added.

---

Problems with the sync: [README](../README.md#troubleshooting). The commands: [COMMANDS.md](COMMANDS.md). A refusal you do not understand: [REFERENCE.md](REFERENCE.md).
