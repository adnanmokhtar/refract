// The OpenCode guard file against hooks of a throwaway project, through V1's door and V2's.
import { mkdirSync, mkdtempSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import guard from '../../templates/tool-adapters/opencode/guardrails.ts'

const root = mkdtempSync(join(tmpdir(), 'opencode-guards.'))
const hook = (name, body) => writeFileSync(join(root, '.claude/hooks', name), `#!/bin/bash\n${body}\n`, { mode: 0o755 })
mkdirSync(join(root, '.claude/hooks'), { recursive: true })
mkdirSync(join(root, '.claude/agents'))
writeFileSync(join(root, '.claude/agents/judge.md'), '')
hook('word.sh', `grep -q purple && { echo 'word: refused' >&2; exit 2; }; exit 0`)
hook('ask.sh', `grep -q deploy && echo '{"hookSpecificOutput":{"permissionDecision":"ask","permissionDecisionReason":"ask: a person runs this"}}'; exit 0`)
hook('judge.sh', `grep -q '"agent_type":"judge"' && { echo 'judge: reads only' >&2; exit 2; }; exit 0`)
hook('slow.sh', `grep -q wait && sleep 30; exit 0`)
hook('broken.sh', 'exit 1')
hook('about.sh', `echo '{"hookSpecificOutput":{"additionalContext":"read by two files"}}'`)
hook('lint.sh', `grep -q unlinted && { echo 'lint: one fault' >&2; exit 2; }; exit 0`)
const list = (...names) => names.map((name) => ({ type: 'command', command: `cd "$CLAUDE_PROJECT_DIR" && .claude/hooks/${name}`, timeout: 3 }))
writeFileSync(join(root, '.claude/settings.json'), JSON.stringify({ hooks: {
  PreToolUse: [
    { matcher: 'Bash', hooks: list('word.sh', 'ask.sh', 'judge.sh', 'slow.sh', 'broken.sh') },
    { matcher: 'Edit|Write|MultiEdit', hooks: list('word.sh', 'about.sh') },
  ],
  PostToolUse: [{ matcher: 'Edit|Write|MultiEdit', hooks: list('lint.sh') }],
} }))

const v1 = await guard.server({ worktree: root, directory: root })
const v2 = {}
const door = { hook: (name, run) => void (v2[name] = run) }
await guard.setup({ location: { project: { directory: root } }, tool: door, session: door })

let failed = 0
const check = (name, ok, got) => {
  console.log(`${ok ? '  PASS' : '  FAIL'}  opencode guards: ${name}${ok ? '' : `: ${got}`}`)
  if (!ok) failed++
}
const refusal = (call) => call.then(() => '', (error) => error.message)
let id = 0
const both = async (name, tools, args, want) => {
  const one = await refusal(v1['tool.execute.before']({ tool: tools[0], callID: `c${++id}` }, { args }))
  const two = await refusal(v2['execute.before']({ tool: tools[1], id: `c${++id}`, input: args, agent: 'build' }))
  const fits = (got) => (want ? got.includes(want) : got === '')
  check(`${name}, V1`, fits(one), one)
  check(`${name}, V2`, fits(two), two)
}
const shell = ['bash', 'shell']
const patch = (file) => ({ patchText: `*** Begin Patch\n*** Update File: a.ts\n+ok\n*** Add File: ${file}\n+purple\n*** End Patch` })
await both('a plain command runs, a broken hook beside it', shell, { command: 'ls' }, '')
await both('a refused command does not run', shell, { command: 'echo purple' }, 'word: refused')
await both('what a hook would ask about is refused', shell, { command: 'deploy' }, 'ask: a person runs this')
await both('a hook that hangs refuses', shell, { command: 'wait' }, 'no answer in 3 s')
await both('new text is read, not only the path', ['write', 'write'], { filePath: 'a.ts', content: 'purple' }, 'word: refused')
await both('the second file of a patch is read', ['apply_patch', 'patch'], patch('b.ts'), 'word: refused')
await both('a tool with no hook passes', ['read', 'read'], { filePath: 'purple' }, '')
const judged = await refusal(v2['execute.before']({ tool: 'shell', id: 'j', input: { command: 'ls' }, agent: 'judge' }))
check("this project's own agent is named, V2", judged.includes('judge: reads only'), judged)

const edit = { filePath: 'a.ts', oldString: 'a', newString: 'unlinted' }
const told = 'done\nread by two files\nlint: one fault'
const output = { output: 'done' }
await v1['tool.execute.before']({ tool: 'edit', callID: 'e' }, { args: edit })
await v1['tool.execute.after']({ tool: 'edit', callID: 'e', args: edit }, output)
check('text of both hooks joins the result, V1', output.output === told, output.output)
const event = { tool: 'edit', id: 'f', input: edit, agent: 'build', status: 'completed', result: { content: 'done' } }
await v2['execute.before'](event)
await v2['execute.after'](event)
check('text of both hooks joins the result, V2', event.result.content === told, event.result.content)
process.exit(failed ? 1 : 0)
