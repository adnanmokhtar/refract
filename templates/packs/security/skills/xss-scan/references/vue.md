# xss-scan: Vue and Nuxt

- `v-html`, `innerHTML` in render functions or `useHead`. `:href` is never checked for a scheme.
- No CSP or CSRF built in: `nuxt-security`, `nuxt-csurf`, or the host's config.
- `NUXT_PUBLIC_*`, `runtimeConfig.public`, `VITE_*`, `VUE_APP_*` ship. Maps: Nuxt `sourcemap.client: true`.
