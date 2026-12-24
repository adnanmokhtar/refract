---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
paths-origin: pack-default-4a839a9c
name: auth-discipline
description: Auth / identity discipline
kind: rule
---

# Sign-in and access

> **Hard rule.** Who you are is settled once, at sign-in. What you may do is settled on every request, on the server, for that very object. A route nobody opened on purpose is closed. "Signed in" never means "allowed", and a hidden button guards nothing.

## Must: access

- **One place decides** (`can(actor, action, resource)`, a guard, a policy). No role strings in handlers.
- **Refuse by default**, by a global guard; a public route says so on itself.
- **Put owner and tenant in the query** (`WHERE id = ? AND tenant_id = ?`), on reads, writes, lists, exports, files, sockets and jobs. "Not yours" and "not there" look the same: 404.
- **Role, tenant and owner come from the session**, never from a body, query, header, or a field bound in bulk.
- **When a role is taken away, it is gone at once**, or within a token's short life. Know which.

## Must: identity

- **Passwords** through argon2id or bcrypt with the parameters of `THR-PASSWORD-HASH`. Where it is the only factor, ask for 15 characters or more, no composition rules (NIST SP 800-63B-4), and refuse known leaked ones.
- **Sessions**: a new id at sign-in and at each rise in power, an idle and an absolute end, ended on the server at sign-out, password change, and removal of the user.
- **Tokens** live as short as `THR-TOKEN-TTL` says. A refresh token works once; using it again ends its family. Cookies are `HttpOnly`, `Secure`, `SameSite`; a request a cookie signs in needs a CSRF defence.
- **Checking a JWT**: algorithm pinned, signature, `iss`, `aud`, `exp`. Decoding is not checking.
- **OAuth and OIDC**: code flow with PKCE, `state` and `nonce` tied to this browser, exact redirect URI. Join an existing account only on an email the provider says is verified.
- **Limit tries** on sign-in, reset and MFA, by account and by address. Slow down rather than lock for good: a lock lets anyone shut a user out.
- **One answer, one duration** for unknown user, wrong password and closed account.
- **Reset, invite and email-change links**: random, stored hashed, short, once, bound to the user, an invite also to its tenant. A password change by any path ends the open reset links. The host in the link comes from settings, not from the request.
- **MFA backup codes** work once and are stored hashed.
- **Ask again** before changing email, password or MFA, or showing a secret.

## Must not

- Keep a token in `localStorage`: one injected script takes it.
- Compare secrets with `==`: use the constant-time call.
- Log a password, token, code or reset link.

Shape: `ai/patterns/auth-architecture.md`. Check: `/audit-access-control`.
