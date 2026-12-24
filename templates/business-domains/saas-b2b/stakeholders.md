# SaaS B2B: who uses it and what they need

The person who uses it, the one who pays and the ones who can refuse it are different people.

## At the customer

| Who | Wants | Says no when |
|---|---|---|
| **User** | the job done, fast, in tools they already have | it is slow, or they cannot tell why an action is refused |
| **Champion** | proof it works, to convince others | no numbers to show |
| **Budget holder** | cost that does not surprise, seats that are used | unused seats, an unexpected overage |
| **IT administrator** | single sign-on, people added and removed by directory, few tickets | each person is handled by hand |
| **Security** | report, audit log, sub-processors, incident terms | one missing answer |
| **Procurement and legal** | their contract, yearly invoice, purchase order | card only, terms fixed |
| **Accounts payable** | an invoice that matches the order | wrong entity, tax id or number |

## At the vendor

| Who | Decides by |
|---|---|
| **Sales** | pipeline, days to close, what blocked the deal |
| **Customer success** | usage falling, seats unused, renewal dates |
| **Support** | who, plan, role, last errors, before asking the customer |
| **Finance** | recurring revenue, deferred revenue, failed payments, retention |
| **Product** | features used per plan, where new workspaces stop |

## Outside

- **Auditor**: samples real changes and access removals through the year.
- **Partners and integrators**: need service accounts, stable versions, a test workspace.
- **The customer's own customers**: their data is inside and they never signed with you. Their requests go through the customer.

## Permissions that matter

- Owner: billing, deletion, transfer. Admin: people and settings, not the owner. Member: work. Viewer: read.
- Billing contact: invoices without the data.
- Vendor support: read, for a time, recorded. Writing needs the customer's yes.
- API key: never more than its maker held, and only the scopes chosen.

## Two ways of selling

Self-service means a card, instant start and a public price. Sales-led means a contract, a review, invoices and hand-set limits. Both can live in one product, but billing, limits and onboarding must handle **both** from the start. Half of each serves nobody: the contract customer meets a card form.
