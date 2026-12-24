# xss-scan: Svelte and SvelteKit

- **Raw sink.** `{@html …}`. `href={…}` is never checked for a scheme.
- **CSP.** `kit.csp` in `svelte.config.js`. No framing header by default.
- **CSRF.** Origin check on by default; `checkOrigin: false` is the finding.
- **Bundle.** `PUBLIC_*`; importing `$env/*/private` in client code already fails the build.
