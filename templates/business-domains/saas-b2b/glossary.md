# SaaS B2B: glossary

A business subscribes; its people use the product inside one workspace.

## Entities

| Entity | What gets missed |
|---|---|
| **Workspace** (organisation, tenant) | pick one word and keep it; "account" is ambiguous. Trial, active, past due, cancelled, deleted after a grace period |
| **User** | one sign-in identity across all workspaces |
| **Member** | a user inside **one** workspace, with a role there: invited, active, suspended, removed |
| **Invitation** | for one email, used once, expires |
| **Plan** | versioned once published, not edited |
| **Seat** | a place that is **billed**; guests and viewers often take none |
| **Usage record** | one metered event, counted once by its key |
| **Invoice** | fixed once finalised; corrected by a credit note |
| **API key** | personal: ends with its member; service key: belongs to the workspace |
| **Verified domain** | proof that the customer owns `acme.com`, needed before single sign-on is forced |

## Do not confuse

- **Entitlement / permission**: what the workspace paid for; what this person may do. Both must pass.
- **Cancelled / ended**: the customer pressed cancel; access stops, usually at the end of the paid period.
- **Past due / cancelled**: the card failed; nobody asked to leave.
- **Booking / billing / revenue**: signed; invoiced; earned month by month. A yearly payment is not this month's revenue.
- **Net revenue retention**: what last year's customers pay now, over what they paid then. New customers are left out.
- **SSO available / enforced**: may use it; the password no longer works.
- **Created on first sign-in / SCIM**: creates people only; the customer's directory also changes and **removes** them.
- **Impersonation / delegation**: your staff act as a user, recorded; a user lends access.

Data region is a promise per customer. Parent and child organisations change permissions and billing: decide early.
