---
name: smoke-verify
description: "Starts the app for real (\"does it still start\") after a refactor, a dependency change or a sweep, and fails when it does not come up: broken wiring, unregistered routes, import cycles, config that throws at start. Web, server, command line, mobile, library, data."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: smoke-verify

Start the app and watch it come up: the last step of `/optimize`, `/audit`, `/align`, `/refactor` and `/quality-fix`, after the final change. Green tests do not show broken wiring.

**Never against production or shared data.** Read which database, queue and keys the start command uses first. Start-up may run migrations or jobs: if they are not local, stop and say so.

Command from `ai/stack.md` § Scripts, by `PROJECT_KIND`:

| Kind | Start | It passes when |
|---|---|---|
| `frontend-*` | `dev-server-start` when installed, else the dev script | the index route answers 200 **and** the page renders with no error in the console |
| `backend-*`, `api-*` | the server on a free port | it stays up past start-up, health (or `/`) answers below 500, and one route of the changed module answers something other than 404 |
| `cli-*` | `--help` of the entry and of the changed subcommand | exit 0, no stack trace |
| `mobile-*` | the bundler or the build | bundler ready, or build exits 0 |
| `library-*` | import every public entry, from the **built** package, in a throwaway script | import exits 0 |
| `data-*` | the tool's own check (`dbt parse`, `dagster definitions validate`, an Airflow import check), else import the pipeline module | exit 0 |

A worker or scheduler with its own entry has its own wiring: start it too. Several apps: each one the change reaches. Limit 60 seconds unless the app is known to need more. Then stop the processes **you** started and remove the throwaway script.

## One of three, always reported

- **PASS:** the signal in the table was **seen**. Report the address and status, or the exit code. "Should still start" is not a result.
- **FAIL:** it exited, threw or never got there. Paste the **first** error as it is and name the likely kind: wiring, route not registered, import cycle, config, build. The sweep stops. Missing local services or keys: see whether the base commit starts, in a second checkout (never by stashing). It fails there too: `WARN [no-boot-path]`.
- **WARN [no-boot-path]:** nothing to start, or it cannot be started here. Name what is missing. Never a pass.

`--no-boot-check` is only for a repo with nothing to run **and** nothing to import.
