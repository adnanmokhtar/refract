# xss-scan: Vue and Nuxt

- **Raw sinks.** `v-html`, `innerHTML` in render functions or `useHead`. `:href` is never checked for a scheme.
- **CSP and CSRF.** None built in: `nuxt-security`, `nuxt-csurf`, or the host's config.
- **Bundle.** `NUXT_PUBLIC_*`, `runtimeConfig.public`, `VITE_*`, `VUE_APP_*`. **Maps.** Nuxt `sourcemap.client: true`.
