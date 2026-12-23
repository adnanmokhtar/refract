# TypeScript: NestJS, Express / Fastify, Next route handlers

- **Forward / inverse shapes:** `@Post()` on a collection with `@Get(':id')`; `router.post('/invites')`; `POST /x/:id/start`
- **Inverse that is not a DELETE (safe):** `POST /x/:id/archive`, `/cancel`, `/close`, `/void`; a soft-delete flag
- **Mail and erasure:** nodemailer / SES / SendGrid / Resend / Postmark calls; `DELETE /me`, `/account`
