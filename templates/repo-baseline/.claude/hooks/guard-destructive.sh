#!/usr/bin/env bash
# PreToolUse hook for Bash — blocks destructive shell commands.
# Exit 2 = block (Claude sees the stderr reason). Exit 0 = allow.
#
# Detects patterns even inside chained commands (&&, ;, |). Prefers jq for
# robust command extraction, falls back to sed so the hook still works on a
# machine without jq installed.
#
# Configurable via env:
#   CLAUDE_PROTECTED_BRANCHES  comma list (default: main,master + git default)
# Opt out per project: create .claude/.no-guard-destructive

# No pipefail: `printf … | grep -q` ends the writer early on a match, and with pipefail that match reads as a
# miss — always on a text over the pipe's buffer (64 KB), now and then on a short one under load.
set -u
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

[ -f ".claude/.no-guard-destructive" ] && exit 0

payload=$(cat)
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null || true)
  at=$(printf '%s' "$payload" | jq -r '.cwd // empty' 2>/dev/null || true)
else
  cmd=$(printf '%s' "$payload" | sed -nE 's/.*"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | head -n1 | sed -E 's/\\(["\\/])/\1/g; s/\\[nrt]/ ; /g')
  at=$(printf '%s' "$payload" | sed -nE 's/.*"cwd"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -n1)
fi
[ -z "$cmd" ] && exit 0

block() {
  echo "Blocked by guard-destructive: $1" >&2
  echo "If you really need this, run it yourself in your own terminal." >&2
  exit 2
}

W="(\"[^\"]*\"|'[^']*'|[^[:space:];&|]+)"
as_typed=$cmd
# `git -C <dir> push` and `git -c k=v push` are `git push`: drop what stands between git and its verb.
cmd=$(printf '%s' "$cmd" | sed -E "s/(^|[^[:alnum:]_.\/-])git(([[:space:]]+(-C|-c|--git-dir|--work-tree|--namespace)([[:space:]]+|=)$W)|([[:space:]]+(--no-pager|-P|--paginate|-p|--literal-pathspecs|--no-optional-locks)))+[[:space:]]+/\1git /g")

has()  { printf '%s' "$cmd" | grep -qE  "$1"; }
hasi() { printf '%s' "$cmd" | grep -qiE "$1"; }

# ── Protected branch list ────────────────────────────────────────────────
DEFAULT_BRANCHES="main,master"
if GIT_DEFAULT=$(git config --get init.defaultBranch 2>/dev/null) && [ -n "$GIT_DEFAULT" ]; then
  DEFAULT_BRANCHES="$DEFAULT_BRANCHES,$GIT_DEFAULT"
fi
PROTECTED_BRANCHES="${CLAUDE_PROTECTED_BRANCHES:-$DEFAULT_BRANCHES}"
BR_REGEX=$(printf '%s' "$PROTECTED_BRANCHES" | tr ',' '\n' | awk 'NF{printf "%s%s",sep,$0; sep="|"}')

# ── Git push protections ────────────────────────────────────────────────
if has '(^|[;&|()]+[[:space:]]*)git[[:space:]]+push'; then
  # Explicit push to a protected branch (origin main, HEAD:main, :main, …)
  if has "git[[:space:]]+push([[:space:]]+[^[:space:];&|]+)+[[:space:]]+[\"']?\+?([^[:space:];&|]*:)?(refs/heads/)?($BR_REGEX)[\"']?(\$|[[:space:];&|])" \
     || has "git[[:space:]]+push[^;&|]*:(refs/heads/)?($BR_REGEX)[\"']?(\$|[[:space:];&|])"; then
    block "push to a protected branch ($PROTECTED_BRANCHES) — use a feature branch + PR"
  fi
  # Force push — but ALLOW --force-with-lease (the safe form).
  if has 'git[[:space:]]+push([[:space:]]+[^[:space:];&|]+)*[[:space:]]+(-[a-zA-Z]*f[a-zA-Z]*|--force)([[:space:]=]|$)' \
     && ! has '\-\-force-with-lease'; then
    block "force push — use --force-with-lease if you must overwrite remote"
  fi
fi

# ── `git push` with no branch, or of HEAD, from a protected branch ───────
# The command is walked one part at a time, following each `cd`, so that a push is judged by the folder it runs in. A
# `( … )` gives its folder back. After a folder that cannot be read here (a variable), or a `git switch`, the branch is
# not known: only a bare `git push` is then refused, by the session's own branch.
go_to() {
  local d
  d=$(printf '%s' "$1" | grep -oE "^[[:space:]]*$W" | sed -E 's/^[[:space:]]+//; s/\)+$//' | tr -d "\"'")
  # shellcheck disable=SC2016,SC2088  # the literal text of the command is what is compared
  case "$d" in
    '') return ;;
    '~' | '~/'*) d="$HOME${d#\~}" ;;
    '$HOME' | '$HOME/'*) d="$HOME${d#\$HOME}" ;;
    '${HOME}'*) d="$HOME${d#??HOME?}" ;;
  esac
  case "$d" in /* | [A-Za-z]:*) ;; *) d="$at/$d" ;; esac
  if [ "$known" = 1 ] && [ -d "$d" ]; then at=$d; else at=$session; known=0; fi
}
case "$as_typed" in *git*push*)
  [ -d "$at" ] || at=.
  session=$at known=1 outer=''
  while IFS= read -r part; do
    part=${part#"${part%%[![:space:]]*}"}
    part=${part%"${part##*[![:space:]]}"}
    case "$part" in '('*) outer="$known$at" part=${part#"${part%%[!([:space:]]*}"} ;; esac
    part_is() { printf '%s' "$part" | grep -E "^([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*$1" >/dev/null; }
    if part_is 'cd[[:space:]]'; then
      go_to "${part#*cd}"
    elif part_is "git([[:space:]]+(-[cC][[:space:]]+$W|-[^[:space:]]+))*[[:space:]]+(switch|checkout)([[:space:]]|\$)"; then
      known=0
    elif part_is "git([[:space:]]+(-[cC][[:space:]]+$W|-[^[:space:]]+))*[[:space:]]+push([[:space:])]|\$)"; then
      from=$at sure=$known
      in_dir=$(printf '%s' "${part%%push*}" | grep -oE "[[:space:]]-C[[:space:]]+$W" | tail -n1)
      [ -z "$in_dir" ] || go_to "${in_dir#*-C}"
      what=$(printf '%s' "${part#*push}" | sed -E 's/[0-9]*>.*$//; s/\)+[[:space:]]*$//')
      names=$(printf '%s' "$what" | tr ' \t' '\n\n' | grep -vE '^(-.*)?$')
      judged=$known
      case "$what" in *[![:space:]]*) ;; *) judged=1 ;; esac
      case " $what " in *' --dry-run '*) judged=0 ;; *' --tags '*) [ "$(printf '%s\n' "$names" | grep -c .)" -gt 1 ] || judged=0 ;; esac
      case "$(printf '%s\n' "$names" | tail -n +2)" in '' | HEAD | @) ;; *) judged=0 ;; esac
      if [ "$judged" = 1 ]; then
        CURRENT=$(git -C "$at" branch --show-current 2>/dev/null || true)
        if [ -n "$CURRENT" ] && printf '%s' ",$PROTECTED_BRANCHES," | grep -q ",$CURRENT,"; then
          block "you are on protected branch '$CURRENT' — switch to a feature branch"
        fi
      fi
      at=$from known=$sure
    fi
    case "$part" in *')') [ -z "$outer" ] || { known=${outer%"${outer#?}"} at=${outer#?} outer=''; } ;; esac
  done <<PARTS
$(printf '%s\n' "$as_typed" | tr ';&|' '\n\n\n')
PARTS
  ;;
esac

# ── Destructive filesystem operations ───────────────────────────────────
# Normalise quotes so "$HOME/x", '/', etc. are all inspected.
cmd_nq=$(printf '%s' "$cmd" | tr -d "'\"")
# Recursive AND force, in any order, in one token or spread across several. The previous pattern
# required `r` before `f` inside a single flag group, so `rm -fr /`, `rm -f -r /` and `rm -r -f /`
# all walked straight through the guard. Collect every flag token first, then ask the two
# questions separately.
# Walk the tokens instead of pattern-matching the whole invocation. The first attempt used a sed
# expression with \b — a GNU extension BSD sed does not support, so on macOS it matched nothing
# and every rm walked through, which is worse than the bug it replaced. Field-splitting behaves
# identically on both awks.
# A path to the program, capital or long flags, a dangerous target that is not the first one, and an `rm` that touches
# a separator (`(rm …`, `;rm …`) count too.
rm_targets=$(printf '%s\n' "$cmd_nq" | sed -E 's/[;&|()`]/ & /g' | awk '{
  for (i = 1; i <= NF; i++) {
    n = split($i, part, "/")
    if (part[n] != "rm" && part[n] != "\\rm") continue
    flags = ""
    for (j = i + 1; j <= NF && substr($j, 1, 1) == "-"; j++) {
      if ($j == "--") { j++; break }
      if ($j == "--recursive") flags = flags "r"
      else if ($j == "--force") flags = flags "f"
      else if (substr($j, 1, 2) != "--") flags = flags tolower(substr($j, 2))
    }
    if (flags !~ /r/ || flags !~ /f/) continue
    for (; j <= NF && $j !~ /^[;&|()`]$/; j++) print $j
  }
}')
if printf '%s\n' "$rm_targets" | grep -E '^(/(\*)?$|~|\$HOME|\$\{?[A-Za-z_]|\.\./\.\.)' >/dev/null; then
  block "recursive force-delete on /, ~, \$HOME, an unresolved \$VAR, or ../.. — specify a concrete safe path"
fi
if printf '%s\n' "$rm_targets" | grep -E '^/(usr|etc|var|bin|sbin|lib|opt|root|boot)(/|$)' >/dev/null; then
  block "recursive delete targeting a system directory"
fi

# ── Dangerous database operations ───────────────────────────────────────
if hasi 'DROP[[:space:]]+(TABLE|DATABASE|SCHEMA)[[:space:]]+'; then
  block "DROP TABLE/DATABASE/SCHEMA — run manually if intended"
fi
# DELETE FROM without a WHERE on the SAME statement (split on ';').
# `BEGIN{IGNORECASE=1}` is a GAWK extension. macOS ships BWK awk, which ignores it silently — so
# on the platform this repo targets first, `DELETE FROM users where id=1` was BLOCKED (the lower-
# case `where` never matched) while `delete from users` was ALLOWED. Wrong in both directions at
# once. Fold the case in the shell, where the behaviour is the same everywhere.
if printf '%s\n' "$cmd" | tr 'a-z' 'A-Z' | awk 'BEGIN{RS=";"} /DELETE[[:space:]]+FROM[[:space:]]+[A-Za-z_][A-Za-z0-9_.]*/{if($0!~/WHERE/){print "BAD";exit}}' | grep -q BAD; then
  block "DELETE FROM without a WHERE clause — add a WHERE or run manually"
fi
hasi 'TRUNCATE[[:space:]]+TABLE' && block "TRUNCATE TABLE — run manually if intended"

# ── Dangerous system commands ───────────────────────────────────────────
if has 'chmod([[:space:]]+-[a-zA-Z]+)*[[:space:]]+0?777([[:space:]]|$)' \
   || has 'chmod([[:space:]]+-[a-zA-Z]+)*[[:space:]]+a\+rwx([[:space:]]|$)'; then
  block "chmod 777 / a+rwx grants everyone full access — use restrictive perms"
fi
has '(curl|wget)[[:space:]].*\|[[:space:]]*(sudo[[:space:]]+)?(bash|sh|zsh|ksh|fish|dash|csh)([[:space:]]|$)' \
  && block "piping downloaded content straight to a shell is dangerous"
# Redirect into a raw device (but 2>/dev/null and /dev/null etc. are fine).
# The safe-list used to be grepped against the WHOLE command, so any harmless `2>/dev/null`
# anywhere in the line vouched for a `> /dev/disk2` elsewhere in it. Ask the question per
# redirect: is there a data-carrying redirect whose target is NOT one of the safe devices?
if printf '%s' "$cmd" | grep -oE '(^|[^0-9&])>[[:space:]]*/dev/[a-zA-Z][a-zA-Z0-9]*' \
   | grep -qvE '/dev/(null|stdout|stderr|tty|zero|random|urandom)$'; then
  block "redirection into a raw device file can destroy data"
fi
if has '(^|[;&|[:space:]])(mkfs|mkfs\.[a-z0-9]+)([[:space:]]|$)' \
   || has '(^|[;&|[:space:]])dd[[:space:]]+[^|]*(if|of)=/dev/[a-zA-Z]'; then
  block "mkfs/dd against a device node — irreversible data loss"
fi

# ── Destructive git ─────────────────────────────────────────────────────
has 'git[[:space:]]+reset[[:space:]]+--hard'  && block "git reset --hard discards uncommitted changes permanently"
has 'git[[:space:]]+clean[[:space:]]+-[a-zA-Z]*f' && block "git clean -f permanently deletes untracked files"
has 'git[[:space:]]+branch[[:space:]]+-D'     && block "force branch delete — run manually if intended"

# ── Killing by pattern ────────────────────────────────────────────────────
# `pkill -f <path>` matches every process whose command line contains the path — another session's
# test run in the same worktree included — and `killall node` takes down every Node process on the
# machine. Stop a process by the PID you saved when you started it.
has '(^|[;&|[:space:]])pkill[[:space:]]+([^;&|]*[[:space:]])?(-[a-zA-Z]*f|--full)' \
  && block "pkill -f kills every process whose command line matches — stop the one you started by its PID (kill <pid>)"
has '(^|[;&|[:space:]])killall([[:space:]]|$)' \
  && block "killall stops every process of that name on the machine — kill the one you started by its PID"

# ── A path list that may be empty ─────────────────────────────────────────
# `git stash push -- $(cat list)` and `git diff -- $LIST | git apply -R` act on the WHOLE tree when the
# list comes out empty: the stash takes everyone's work, the reverse apply undoes every change. Expand
# the list first, check it is not empty, then pass the paths literally.
has 'git[[:space:]]+stash([[:space:]]+push)?[^;&|]*[[:space:]]--[[:space:]][^;&|]*\$' \
  && block "git stash with a path list from a variable or \$(…) stashes everything when the list is empty — check the list, then pass literal paths"
has 'git[[:space:]]+diff[^;&|]*[[:space:]]--[[:space:]][^;&|]*\$[^;&]*\|[[:space:]]*git[[:space:]]+apply[^;&|]*(-R|--reverse)' \
  && block "git diff -- \$(…) | git apply -R reverts the whole tree when the list is empty — check the list, then pass literal paths"

# ── Fork bomb ───────────────────────────────────────────────────────────
printf '%s' "$cmd" | grep -qF ':(){ :|:& };:' && block "fork bomb"

# ── Accidental package publishing (allow --dry-run) ─────────────────────
for pat in '(npm|yarn|pnpm|bun)[[:space:]]+publish' 'cargo[[:space:]]+publish' 'gem[[:space:]]+push' 'twine[[:space:]]+upload'; do
  if has "$pat" && ! has '(^|[[:space:]])(--dry-run|-n)([[:space:]=]|$)'; then
    block "publishing packages should run in CI or manually, not via the agent"
  fi
done

exit 0
