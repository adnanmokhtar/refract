#!/usr/bin/env bash
# PreToolUse hook (Bash · Read|Grep|Glob · Skill), inside an agent only: its time is kept by a clock, not by its page.
# SubagentStop too: the round has ended, so an agent sent back for a second one gets a clock of its own.
#
# WHY. "Ten minutes on the clock" was a sentence on the tester's page: walks of one change took 17 and 24 minutes. An
# agent does not feel time pass, and a tester whose length nobody knows is a tester people stop sending.
#
#   app-tester           10 minutes   told at 8 to finish, stopped at 10: only closing the app goes through, so it reports
#   exploratory-tester   40 minutes   told at 35, stopped at 40
#   a reader of a change 10 minutes   told once at 10 to hand in what it has; never stopped
#
# A command that would outlive the clock is refused with the time that is left, so no single run eats it.
# A project's own numbers: `"minutes": {"app-tester": 12}` in .claude/testing.json. 0 turns that agent's clock off.
# Opt out per project: .claude/.no-agent-clock
set -u
[ -f ".claude/.no-agent-clock" ] && exit 0
payload=$(cat)
case "$payload" in *'"agent_type"'*) ;; *) exit 0 ;; esac

# Claude Code's own fields: a quote inside the agent's command is written \", so these match none of its text.
text() { printf '%s' "$payload" | tr '\n' ' ' | sed -n 's/.*[{,][[:space:]]*"'"$1"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p'; }
agent=$(text agent_type); agent=${agent##*:}
case "$agent" in
  app-tester) limit=10 ;;
  exploratory-tester) limit=40 ;;
  code-reviewer | ux-reviewer | ui-reviewer | domain-model-auditor | schema-reviewer | security-auditor | performance-reviewer | test-reviewer | plan-critic) limit=10 ;;
  *) exit 0 ;;
esac
own=$(cat .claude/testing.json 2>/dev/null | tr '\n' ' ' | sed -n 's/.*"minutes"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p' | sed -n 's/.*"'"$agent"'"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p')
limit=$((${own:-$limit} * 60))
[ "$limit" -gt 0 ] || exit 0

id=$(text agent_id | tr -c 'A-Za-z0-9_\n-' '_')
[ -n "$id" ] || exit 0
marks="${TMPDIR:-/tmp}/claude-agent-clock"
mkdir -p "$marks" 2>/dev/null || { echo "agent-clock: cannot write $marks, so this agent has no clock." >&2; exit 1; }
case "$payload" in *'"hook_event_name":"SubagentStop"'* | *'"hook_event_name": "SubagentStop"'*) : > "$marks/$id.ended"; exit 0 ;; esac
now=$(date +%s)
[ -s "$marks/$id" ] || echo "$now" > "$marks/$id"
gone=$((now - $(cat "$marks/$id")))
left=$((limit - gone))
soon=$((limit / 5)); [ "$soon" -le 300 ] || soon=300
# Only once the old time is nearly gone: an agent that stopped to wait for its own background run gets one more, not many.
if [ -e "$marks/$id.ended" ] && [ "$left" -le "$soon" ]; then
  rm -f "$marks/$id.ended" "$marks/$id.told"
  echo "$now" > "$marks/$id"
  gone=0 left=$limit
fi

tell() { # once: Claude reads it beside the tool's result, and the call goes on
  [ -e "$marks/$id.told" ] && exit 0
  : > "$marks/$id.told"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"%s"}}\n' "$1"
  exit 0
}

case "$agent" in *-tester) ;; *)
  [ "$left" -gt 0 ] || tell "The clock: $((gone / 60)) minutes are gone. Finish the file in your hand, then hand in what you have and name what you did not read. An audit of a whole area takes the time it needs."
  exit 0 ;;
esac

if [ "$left" -le 0 ]; then
  case "$payload" in *' --stop'* | *' close"'*) exit 0 ;; esac
  echo "The clock: your $((limit / 60)) minutes are over. Write the report now from what you have: what you walked, what you found, and by name each step you did not walk. Only the command that closes the app or the browser still runs." >&2
  exit 2
fi
case "$payload" in *'"tool_name":"Bash"'* | *'"tool_name": "Bash"'*)
  asked=$(printf '%s' "$payload" | tr '\n' ' ' | sed -n 's/.*[{,][[:space:]]*"timeout"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p')
  case "$payload" in *'"run_in_background":true'* | *'"run_in_background": true'*) asked=0 ;; esac
  if [ "$((${asked:-120000} / 1000))" -gt "$((left + 30))" ]; then
    echo "The clock: $left seconds are left. Run it again with a timeout of at most $((left * 1000)) and only the steps that matter most, or write the report." >&2
    exit 2
  fi ;;
esac
[ "$left" -gt "$soon" ] || tell "The clock: $left seconds of your $((limit / 60)) minutes are left. Finish the step in your hand, look at its pictures, close the app and write the report; list what you did not walk."
exit 0
