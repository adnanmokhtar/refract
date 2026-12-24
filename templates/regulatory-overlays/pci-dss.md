# PCI-DSS overlay (Payment Card Industry Data Security Standard)

> `/setup-project` appends this to `ai/business-compliance.md` when PCI-DSS is in the project's constraints (Phase 4.4b.1). Current: **v4.0.1**; every dated requirement is in force since 2025-03-31. Checked against its text 2026-12.

## Scope: stay out of it

Any system that stores, processes or transmits card data is in scope, and so is what connects to it. Passing it through to the provider counts. **Decide first: the card goes from the browser to the provider's hosted field, and your server sees only a token.**

- **Card data**: the number (PAN), name, expiry, service code.
- **Sensitive authentication data**: full track, CVV/CVC, PIN. Never kept after authorisation, not even encrypted.

| How you take cards | Form |
|---|---|
| Redirect or provider's iframe, nothing else touches the card | SAQ A |
| Your page controls the payment form or its scripts | SAQ A-EP, far longer |
| Your server receives the card | SAQ D, everything |

SAQ A sites must confirm they are **not open to script attacks**; A-EP and D sites list and authorise every payment-page script (6.4.3) and detect tampering (11.6.1). The largest merchants (level 1) need an on-site assessor; the card brands and your acquirer set the levels.

## Storage

- A stored PAN is unreadable: tokens, truncation, strong encryption, or a **keyed** hash (3.5.1.1). Disk encryption alone counts only for removable media (3.5.1.2).
- Shown: at most the BIN and last four, and more only for a role with a business need (3.4.1).
- Truncated digits beside a hash or a lookup table that rebuilds them is a stored PAN.
- Key custody is split and documented, with rotation.

## Handling

- TLS 1.2 or later. Segment the card environment, or the whole network is in scope.
- No live card numbers outside production. Test cards only.
- A current diagram of every place card data goes.

## Access

- MFA for **all** access into the card environment, not only admins (8.4.2).
- One account per person. **Access reviewed every six months** (7.2.4). Passwords of 12 characters or more. Idle sessions end at 15 minutes. Lock after 10 failures for 30 minutes.

## Logs and tests

- Log every access to card data, admin action, failed login and log access. Review daily, automatically. Keep **12 months, 3 at hand**.
- Watch critical files for change; keep clocks in step.
- Scans inside and out **every three months**, the outside one by an approved vendor, and after a significant change. Penetration test every 12 months; segmentation too (service providers: every 6).
- Critical patches within one month of release (6.3.3).
- Public web apps sit behind an automated defence that blocks attacks (6.4.2). A yearly code review no longer replaces it.

## Incidents

A response plan tested every 12 months, with someone on call day and night. Tell the acquirer and brands at once, as the contract says. Keep the evidence.

## Anti-patterns (look compliant, fail PCI)

- "The provider handles it", while the card passes through your server.
- A full PAN in a log line, ticket, screenshot, chat or email: that system is now in scope.
- CVV kept for repeat billing. Use the provider's saved token.
- Production copied to staging with card data in it.
- A new marketing script on the payment page that nobody approved.
- Compliant once a year, drifting between.

## Cross-references

`gdpr.md` for the customer behind the card, `soc2.md` for B2B, `hipaa.md` for patient payments. `iso-27001.md` is planned, not shipped. Authority: pcisecuritystandards.org, then your acquirer and the brands.
