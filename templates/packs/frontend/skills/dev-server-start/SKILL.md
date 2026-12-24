---
name: dev-server-start
description: "Use before anything that opens localhost: starts one app of the project in the background, or finds the one already running, and returns its address once it answers."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: dev-server-start

One app, one server, one address. Use the project's own script; never invent a command.

## Run

1. **Choose the app.** Look upward for a workspace (`pnpm-workspace.yaml`, `workspaces`, `turbo.json`, `nx.json`, `lerna.json`, `rush.json`). None: this folder. In a workspace the root `dev` often starts every app (`turbo run dev`, `nx run-many`, `pnpm -r dev`,
   `concurrently`): never run it. List the members with their own `dev` script **and** a framework config. `app_target` given: that one. One app: take it and say so. More than one and no target: stop with `workspace-target-ambiguous` and print
   `<dir> — <dev script> — <framework> — <port>` for each. A member with `dev` and no framework config is named, not dropped.
2. **Command.** `scripts.dev` (else `start`) of that app, with the manager the root lock-file names (`pnpm-lock.yaml`, `yarn.lock`, `bun.lock` or `bun.lockb`, `package-lock.json`), through the workspace runner: `pnpm --filter <member> dev`, `npm run dev -w <member>`,
   `yarn workspace <member> dev`, `bun run --filter <member> dev`, `npx --no turbo run dev --filter=<member>`. No script and no framework config: stop, `dev-server-not-applicable`.
3. **Port.** `port_override`, then the app's config or its `--port`, then the default (Vite and SvelteKit 5173, Angular 4200, others 3000).
4. **Already running?** A file the framework itself wrote about its running server wins (Next 16 keeps one; check its place for that version). Else `lsof -nP -iTCP:<port> -sTCP:LISTEN`. A node or bun process there may be a **sibling** app: ask the page for something only this app shows before
   using it. Then `already-running`. Anything else on the port: try the next, three times at most.
5. **Start.**

```bash
mkdir -p "$WS_ROOT/.claude"
LOG="$WS_ROOT/.claude/dev-server${MEMBER:+.$MEMBER}.log"; PIDF="$WS_ROOT/.claude/dev-server${MEMBER:+.$MEMBER}.pid"
( cd "$PROJECT_ROOT" && exec nohup <pkg-manager> dev ) > "$LOG" 2>&1 &
echo $! > "$PIDF"
[ -s "$PIDF" ] && kill -0 "$(cat "$PIDF")" 2>/dev/null || { echo "dev-server-start: no live PID recorded"; exit 1; }
```

6. **Wait** up to 60 s for a 200 or 304 whose body holds the app's mount point. Too long, or gone within 2 s: print the last 30 log lines and stop (`dev-server-timeout`). `ENOSPC` on Linux is the file-watch limit.

Never with `NODE_ENV=production` or `CI=true`. Never two servers for one app.

## Output

```
dev-server-start
  root: <app>   (workspace: <tool>; <n> app members)
  cmd: <command>   port: <port>   mode: started-fresh | already-running
  pid: <pid>   url: http://localhost:<port>   log: <path>   ready-after: <s>
```

To stop a `started-fresh` one: end the recorded process, then what still listens on that port, and remove the pid file. Never stop one that was already running, and never commit these files.
