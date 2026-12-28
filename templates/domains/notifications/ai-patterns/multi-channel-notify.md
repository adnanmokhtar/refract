---
name: multi-channel-notify
description: "Pattern: Multi-channel notification dispatch"
kind: ai-pattern
---

# Pattern: Multi-channel notification dispatch

For people messaged by more than one channel, or marketing and service messages in one codebase. One service mail through one provider: a queue and a unique key are enough.

| Category | Examples | Opt out |
|---|---|---|
| `transactional` | receipt, password reset, code, security alert | no |
| `account` | renewal, failed payment, plan change | limited, with a warning |
| `marketing` | offers, win-back, recommendations | always; needs consent where the law says so |
| `operational` | digests, reports to staff | yes |

- **`notifications.send({ event, userId, template, data })`** is the only door: one row per channel, queued, in the caller's transaction. The **template** declares category, channels, languages and allowed fields, so the caller cannot lie about the category.
- **Unique `(event_key, user_id, channel)`**, the key from the cause (`order:123:shipped`).
- **Worker**: claim (`queued` to `sending`, one conditional update) → consent, suppression by address, limits per person and per tenant a day → render (a missing field throws; our fault, so alert and do not retry) → send with the row's id as key where supported → `sent`, which means accepted.
- **Errors**: bad address, suppress it. Surely not sent (429, refused connection), retry. **Timeout, or a row left in `sending` by a crash: unknown.** Ask the provider by your reference where it can be asked; else repeat when a second copy is harmless (security, codes) and leave it when it is not (marketing, texts that cost money). A row another worker is sending now is left alone.
- **Provider webhooks**: verify, find by `provider_message_id`, move only forward ("delivered" may arrive before "sent"), handle every record in a batch. Permanent bounce or complaint: suppress the address. "Opened" is not reliable: mail apps load images by themselves.
- **Codes and resets**: a "send by text instead" button, to a number verified before. Do not wait in memory for a bounce. A missing translation sends the default language and alerts; marketing may wait.
- **Unsubscribe**: visible link plus `List-Unsubscribe` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click` (RFC 8058). The one-click POST works without a session. **A plain GET only shows a page**: scanners open links. Marketing texts need prior consent (US and EU), and STOP words work.
- **Senders**: marketing on another domain and stream, so its complaints do not stop password resets. SPF, DKIM and DMARC on both.
- **Quiet hours** in the person's own time zone. Push tokens the provider reports as gone are removed. Links come from your configured host.
- **Watch** delivery, bounce, complaint and unsubscribe rates per template.

A marketing template without unsubscribe headers fails the build.
