---
purpose: What one ordinary /delegate run does not need — each CLI's launch, read-only and resume facts, the read-only answers, the rework loop, how to read a run that went wrong, and the sandbox for testing the relay. commands/delegate.md names the section to open.
---

# /delegate: the rare cases

Open the one section [`commands/delegate.md`](../../commands/delegate.md) names.

## Implementers

What the relay passes, read from vendor docs on 2026-08-20. CLIs move: the relay reads `<cli> --help` again before it claims a
read-only mode, and `impl_profile()` / `impl_argv()` in `delegate-relay.sh` are the live truth.

| CLI | Write run | Read-only | `--session=` |
|---|---|---|---|
| `claude` | `-p --output-format json --permission-mode acceptEdits` | `--permission-mode plan` | yes |
| `codex` | `exec --json --sandbox workspace-write` | `--sandbox read-only` | yes |
| `cursor-agent` | `-p --output-format json --force --trust` | `--plan` | yes |
| `gemini` | `-p --output-format json --approval-mode yolo` | `--approval-mode plan` | yes |
| `copilot` | `-p --output-format json --no-color --allow-all-tools` | `--mode plan` | yes |
| `opencode` | `run --agent build`, needs `--model` | `--agent plan` | no |
| `aider` | `--message --yes-always --no-auto-commits --no-dirty-commits` and more | `--dry-run` | no |
| `cline` | `--json -v --auto-approve true` | `--plan --auto-approve false` | no |
| `kimi` | `-p` | **none** | no |
| `qwen` | `-p --output-format json --approval-mode yolo` | `--approval-mode plan` *(unverified)* | no |

- **Aider commits by default**, the person's own uncommitted work first. The relay pins both switches off and gives no way back.
- **"no" is about the relay, not the CLI.** `opencode`, `qwen`, `kimi` and `aider` have some resume of their own; `cline`'s is broken
  under `--json` (cline#10856). The relay refuses `--session=` there (exit 2). Never pass the vendor's own flag by hand: a guessed
  resume is a fresh run that looks like a continuation.
- `cursor-agent` and `cline` have headless CLIs although their editors do not. `continue` and `windsurf` have none and cannot be
  implementers.
- The relay's other flags: `--brief=`, `--repo=`, `--out=`, `--accept-unenforced`, `--allow-self`, `--no-commit-shim`, `--list`, `--quiet`.

## Read-only

Three questions, two fields. Never merge them.

`readOnly.enforcement`, what the tool can do:

| Value | Meaning |
|---|---|
| `not-requested` | a write run |
| `enforced` | the CLI documents a read-only mode, the relay passed it, its installed `--help` still lists it |
| `unverified` | the installed `--help` does not list it: refused unless accepted |
| `unenforceable` | the CLI has no such mode (today `kimi`): refused unless accepted |

`readOnly.violation`, what the tree shows:

| Value | Meaning |
|---|---|
| `true` | the tree moved. Proof of a change, not of who made it. The whole run is untrusted: report it, do not land it |
| `false` | the fingerprint was complete and nothing moved |
| `null` | a write run, or coverage was incomplete. Never report it as `false` |

`false` covers paths git can see inside this repo and nothing else: not ignored files, `$HOME`, `/tmp`, the network, or an edit that
was undone.

**Refused (exit 5):** offer two ways forward, and say they are not equal: another CLI, or a best-effort run with
`delegate-relay.sh --accept-unenforced`, which leans on the git tripwire alone.

**A second opinion:** compare its diagnosis with yours on the same files. Where two vendors disagree is where to look.

## Rework rounds

`--max-rounds=N`. You run the loop, because "fix or approve" is a judgement on the diff. Each round is one relay call.

| | CLI the relay can resume | the other five |
|---|---|---|
| Next round | `--session=<sessionId>` from `result.json` | a fresh process that remembers nothing |
| Fix brief | the findings only | everything: task, state now, findings, what not to touch |

`sessionId` is `null` when the CLI printed none: treat it as the right column. Say in the report which shape each round took.

| Ends when | Then |
|---|---|
| **APPROVED**: G6 green by you, G7 satisfied | stop and report; the person commits |
| **ROUNDS EXHAUSTED** | report the findings left and the last diff; never spend one more |
| **NO PROGRESS**: an empty diff, or one finding survives two rounds in a row | stop now. The brief is wrong: rewrite it or take the task back |
| **HEAD MOVED** in any round | stop the whole loop; never dispatch on top of a tree the implementer committed to |

- The last round's work stays in the tree, uncommitted, so each later round needs `--allow-dirty`.
- Every round gets G5, G6 and G7 in full. You write each fix brief, with test names and `path:line`.
- N above 3: stop and split the task. Four supervised tries means it was not one bounded task.
- The same correction on the same kind of task, run after run: fix how you write the brief, or stop sending that kind there.

## When a run goes wrong

`result.json` is contract `delegate-relay.result.v1`:

```json
{
  "status": "completed | failed | timeout", "exitCode": 0, "signal": null, "timedOut": false, "selfTarget": false,
  "git": { "headBefore": "…", "headAfter": "…", "headMoved": false, "diffBase": "…", "commitsAhead": 0, "commits": [],
           "committedFiles": [], "stagedAtEnd": false, "dirtyAtStart": false, "fingerprintComplete": true },
  "touchedFiles": ["src/clients/retry.ts"],
  "readOnly": { "requested": false, "enforcement": "not-requested", "helpProbe": "skipped", "violation": null, "coverage": "…" },
  "commitShim": "enabled", "shimDenials": 0, "sessionId": null, "sessionIdSource": null, "resumeHint": null,
  "violations": [], "notes": [], "committed": false, "landedBy": null
}
```

**`committed: false` means the relay did not commit.** Whether anyone did is `git.headMoved`. The diff and `touchedFiles` are taken
against `git.diffBase`, the HEAD before the run, so committed work still shows.

| What you see | What it is, and what to do |
|---|---|
| `headMoved: true` | The implementer committed. The run failed. Report `git.commits` (also `commits.txt`) and review the diff as usual. Never squash; undoing the commit with a soft reset to `headBefore` is the person's choice. |
| `headMoved: true`, `touchedFiles` empty | History was rewritten or checked out. Read `notes` and `git reflog` before concluding anything. |
| `shimDenials` above 0 | It tried to land its own work and was refused. Put it in the report. |
| `stagedAtEnd: true` | It staged; the diff covers staged and untracked files too. |
| exit 0, nothing touched | Usually a permission its headless mode refused. Read `stdout.log`. |
| fast non-zero exit | Often not logged in. Quote its own error. A sandboxed parent on macOS can hide the Keychain: check outside the sandbox before you say so. |
| `status: timeout` | A half-finished edit may be in the tree. Review it, or let the person discard it. |
| old artifacts appear in git | Files of an earlier run that were already tracked. Untrack those; new ones ignore themselves. |

## Exercising the relay itself

The relay refuses its own repository (exit 6), because an implementer that commits there commits the relay's evidence with
its work. Use a throwaway repo and a stub CLI. `kimi` is the cheapest stub: the relay asks it only for `--version`.

```bash
SB="$(mktemp -d)"; export HOME="$SB/home"; mkdir -p "$SB/home" "$SB/bin" "$SB/repo"
git -C "$SB/repo" init -q && printf 'seed\n' > "$SB/repo/file.txt"
git -C "$SB/repo" add file.txt && git -C "$SB/repo" commit -qm seed

printf '#!/bin/sh\ncase "$1" in --version) echo stub; exit 0;; esac\nprintf x > a.txt\n' > "$SB/bin/kimi"
chmod +x "$SB/bin/kimi"

PATH="$SB/bin:$PATH" bash scripts/delegate-relay.sh --implementer=kimi \
  --repo="$SB/repo" --brief=<(echo "edit a.txt") --timeout=60
```

`scripts/test-delegate-relay.sh` is this as a fixture: commits behind the shim, alias routes, an `add -A` sweep, dry runs, a dirty
baseline, the self-target refusal through a symlink. Run it after any change to the relay.
`--dry-run` and `--list` are safe anywhere: a dry run writes its brief to a temp directory unless `--out=` says otherwise.
