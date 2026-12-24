# SaaS B2B: glossary

A business subscribes; its people use the product inside one workspace.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Workspace** (organisation, tenant) | the wall around one customer's data. Pick one word and keep it; "account" is ambiguous | trial, active, past due, cancelled, deleted after a grace period |
| **User** | one sign-in identity, one email, across all workspaces | unverified, active, deactivated |
| **Member** | a user inside **one** workspace, with a role there | invited, active, suspended, removed |
| **Invitation** | for one email, used once, expires | pending, accepted, expired, revoked |
| **Role / permission** | a named bundle; one single ability | |
| **Plan** | what you sell: price, limits, features. A published plan is versioned, not edited | draft, public, archived |
| **Subscription** | this workspace on that plan, with seats and dates | trialing, active, past due, paused, cancelled |
| **Seat** | a place that is **billed**. Guests and viewers often take none | |
| **Usage record** | one metered event, counted once by its key | recorded, billed |
| **Invoice** | fixed once finalised; corrected by a credit note | draft, open, paid, past due, void, uncollectible |
| **API key** | personal: ends with its member; service key: belongs to the workspace | active, revoked, expired |
| **Audit log** | append only: who, what, before, after, from where | |
| **Verified domain** | proof that the customer owns `acme.com`, needed before single sign-on is forced | pending, verified |

## Do not confuse

- **User / member**: removing someone from a workspace does not delete the user.
- **Plan / subscription**: a price change on the plan does not move existing subscribers unless you decide it does.
- **Entitlement / permission**: what the workspace paid for; what this person may do. Both must pass.
- **Trial / free plan**: ends by itself; never ends.
- **Cancelled / ended**: the customer pressed cancel; access stops, usually at the end of the paid period.
- **Past due / cancelled**: the card failed; nobody asked to leave.
- **Upgrade / downgrade**: applied and charged now; applied at period end.
- **Booking / billing / revenue**: signed; invoiced; earned month by month. A yearly payment is not this month's revenue.
- **Net revenue retention**: what last year's customers pay now, over what they paid then. New customers are left out.
- **SSO available / enforced**: may use it; the password no longer works.
- **Created on first sign-in / SCIM**: creates people only; the customer's directory also changes and **removes** them.
- **Impersonation / delegation**: your staff act as a user, recorded; a user lends access.

## Shapes

Shared tables with a tenant key (most), a schema each, or a database each (some large customers ask for it). Data region is a promise per customer. Parent and child organisations change permissions and billing: decide early.
