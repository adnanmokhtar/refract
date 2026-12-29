// Runs the hooks of `.claude/settings.json` when OpenCode is the driver. That file is the only list:
// a hook added there runs here too. OpenCode V2 calls `setup()`, V1 (1.18.29 or later) calls `server()`.
//
// A hook that blocks throws, and the tool call does not run. OpenCode cannot ask in the middle of a
// call, so a hook that would ask blocks as well, and the person runs that step.
// Not run here: SessionStart (`instructions` in opencode.json loads that text), and Stop and
// SubagentStop, which have no counterpart that can refuse a finish: pre-commit and CI run those gates.

import { spawn } from "node:child_process"
import { existsSync, readFileSync } from "node:fs"
import { isAbsolute, join, resolve } from "node:path"

type Args = Record<string, string | undefined>
type Call = { name: string; input: Args }
type Answer = { block?: string; text?: string }
type Group = { matcher?: string; hooks: { type: string; command: string; timeout?: number }[] }

// The parts of OpenCode's own types used here: the plugin packages are not a dependency of the project.
type V1Input = { tool: string; callID: string; args?: Args }
type V2Event = { id: string; tool: string; input: Args; agent?: string; status?: string; result: { content?: unknown } }
type Door<E> = (name: string, handle: (event: E) => Promise<void>) => Promise<unknown>
type V2Context = {
  location: { project: { directory: string } }
  tool: { hook: Door<V2Event> }
  session: { hook: Door<unknown> }
}

// OpenCode's tools by Claude Code's names, the ones the matchers in settings.json are written for.
function calls(tool: string, args: Args, root: string): Call[] {
  if (tool === "bash" || tool === "shell") return [{ name: "Bash", input: { command: args.command ?? "" } }]
  const at = (path = "") => (isAbsolute(path) ? path : resolve(root, path))
  if (typeof args.patchText === "string") return patched(args.patchText, at)
  const file_path = at(args.filePath ?? args.path ?? args.file_path)
  if (tool === "write") return [{ name: "Write", input: { file_path, content: args.content ?? "" } }]
  if (tool === "edit") {
    const old_string = args.oldString ?? args.old_string ?? ""
    const new_string = args.newString ?? args.new_string ?? ""
    return [{ name: "Edit", input: { file_path, old_string, new_string } }]
  }
  return []
}

// One patch writes several files: each is a call of its own, with the lines it adds.
function patched(patch: string, at: (path: string) => string): Call[] {
  const found: Call[] = []
  for (const line of patch.split("\n")) {
    const file = line.match(/^\*\*\* (?:(Add|Update|Delete) File|Move to): (.+)$/)
    if (file) {
      const added = { content: "", new_string: "" }
      found.push({ name: file[1] === "Add" ? "Write" : "Edit", input: { file_path: at(file[2].trim()), ...added } })
    } else if (line.startsWith("+") && found.length) {
      const { input } = found[found.length - 1]
      input.content += `${line.slice(1)}\n`
      input.new_string = input.content
    }
  }
  return found
}

function run(command: string, seconds: number, root: string, payload: object): Promise<Answer> {
  return new Promise((done) => {
    const child = spawn("bash", ["-c", command], { cwd: root, env: { ...process.env, CLAUDE_PROJECT_DIR: root } })
    let out = ""
    let err = ""
    const timer = setTimeout(() => {
      child.kill()
      done({ block: `${command}: no answer in ${seconds} s` })
    }, seconds * 1000)
    child.stdout.on("data", (chunk) => (out += chunk))
    child.stderr.on("data", (chunk) => (err += chunk))
    child.stdin.on("error", () => {}) // a hook that answers without reading its input
    child.on("error", (error) => (clearTimeout(timer), done({ block: `${command}: ${error.message}` })))
    child.on("close", (code) => {
      clearTimeout(timer)
      if (code === 2) return done({ block: err.trim() || out.trim() || `${command} refused this call` })
      let said: Args = {}
      try {
        said = JSON.parse(out).hookSpecificOutput ?? {}
      } catch {
        // Most hooks answer with their exit code alone.
      }
      const refused = said.permissionDecision === "deny" || said.permissionDecision === "ask"
      done(refused ? { block: said.permissionDecisionReason ?? command } : { text: said.additionalContext })
    })
    child.stdin.end(JSON.stringify(payload))
  })
}

async function fire(root: string, event: string, call?: Call, agent?: string): Promise<Answer[]> {
  const settings = join(root, ".claude/settings.json")
  if (!existsSync(settings)) return []
  const groups: Group[] = JSON.parse(readFileSync(settings, "utf8")).hooks?.[event] ?? []
  const hooks = groups
    .filter(({ matcher }) => !call || !matcher || matcher === "*" || new RegExp(`^(?:${matcher})$`).test(call.name))
    .flatMap((group) => group.hooks)
    .filter((hook) => hook.type === "command")
  const payload = {
    hook_event_name: event,
    cwd: root,
    permission_mode: "dontAsk",
    // Named only for this project's own agents: the hooks read a missing name as the main session.
    ...(agent && existsSync(join(root, `.claude/agents/${agent}.md`)) ? { agent_type: agent } : {}),
    ...(call ? { tool_name: call.name, tool_input: call.input } : {}),
  }
  return Promise.all(hooks.map((hook) => run(hook.command, hook.timeout ?? 60, root, payload)))
}

// What a hook tells the model before a call. OpenCode shows text only with the call's result.
const waiting = new Map<string, string[]>()

async function before(root: string, id: string, tool: string, args: Args | undefined, agent?: string): Promise<void> {
  const answers: Answer[] = []
  for (const call of calls(tool, args ?? {}, root)) answers.push(...(await fire(root, "PreToolUse", call, agent)))
  const blocks = answers.flatMap(({ block }) => block ?? [])
  if (blocks.length) throw new Error(blocks.join("\n"))
  waiting.set(id, answers.flatMap(({ text }) => text ?? []))
}

async function after(root: string, id: string, tool: string, args: Args | undefined, agent?: string): Promise<string> {
  const said = waiting.get(id) ?? []
  waiting.delete(id)
  for (const call of calls(tool, args ?? {}, root)) {
    for (const { block, text } of await fire(root, "PostToolUse", call, agent)) said.push(block ?? text ?? "")
  }
  return said.filter(Boolean).join("\n")
}

export default {
  id: "refract.guardrails",

  async setup(ctx: V2Context) {
    const root = ctx.location.project.directory
    await ctx.tool.hook("execute.before", (event) => before(root, event.id, event.tool, event.input, event.agent))
    await ctx.tool.hook("execute.after", async (event) => {
      const text = await after(root, event.id, event.tool, event.input, event.agent)
      if (!text || event.status !== "completed") return
      const { content } = event.result
      const more = Array.isArray(content) ? [...content, { type: "text", text }] : `${content ?? ""}\n${text}`
      event.result = { ...event.result, content: more }
    })
    await ctx.session.hook("compaction", async () => void (await fire(root, "PreCompact")))
  },

  async server({ worktree, directory }: { worktree: string; directory: string }) {
    const root = existsSync(join(directory, ".claude")) ? directory : worktree
    return {
      "tool.execute.before": (input: V1Input, output: { args: Args }) => before(root, input.callID, input.tool, output.args),
      "tool.execute.after": async (input: V1Input, output: { output: string }) => {
        const text = await after(root, input.callID, input.tool, input.args)
        if (text) output.output += `\n${text}`
      },
      "experimental.session.compacting": async () => void (await fire(root, "PreCompact")),
      event: async ({ event }: { event: { type: string } }) => {
        if (event.type === "session.idle") await fire(root, "Notification")
      },
    }
  },
}
