<!-- setup-project:managed start id=web-frontend-nextjs.claude.rules.web-frontend-nextjs v=1.0.0 track=web-frontend-nextjs -->
# Next.js rules

The rules a diff breaks most. All of them, by version: `ai/conventions/web-frontend-nextjs.md`.

- `"use client"` only where a hook or browser API needs it, as low in the tree as it goes.
- A file with a database client, a secret or file access MUST NOT reach a client file; `import "server-only"` makes the build prove it.
- Across the boundary: plain JSON, and only the fields the client shows.
- A Server Action checks session, permission and input itself, and revalidates what it changed. Never log raw `FormData`.
- State the cache of every `fetch()`. No per-user data in a shared cache.
- Independent reads start together.
- Access is checked beside the data, never only in middleware or a layout.
- `next/image` with a size; preload only the largest image above the fold.

## Project-specific anchors

(Phase 4.6 will inject the project's actual `next.config` settings, ESLint rules, and styling system here.)
<!-- setup-project:managed end -->
