# xss-scan: Svelte and SvelteKit

- `href={…}` is never checked for a scheme. CSP: `kit.csp`. No framing header by default.
- The CSRF origin check is on by default; `checkOrigin: false` is the finding.
- `PUBLIC_*` ships; importing `$env/*/private` in client code already fails the build.
