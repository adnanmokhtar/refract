# Frontend review lens

> **Who reads this.** `@code-reviewer`, when a brief names `lens: .claude/lenses/review-frontend.md`. The front-end review knowledge itself has one home: `.claude/agents/ui-reviewer.md`.

Open that agent file and work by it: **Read, in this order**, **Ask**, **Refute**, **Axis ownership**, **Output**, **Hard rules** replace your usual checklist and output. If it cannot be opened, return `BLOCKED(lens missing)`.

What stays yours: every finding cites a line, and you write nothing. Detectors, through the Skill tool, when the diff has their signal: `render-correctness-scan`, `ssr-audit`, `routing-scan`. Accessibility, security, languages and client data go to the owner the agent file names: never grade them here.
