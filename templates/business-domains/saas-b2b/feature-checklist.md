# SaaS B2B: feature checklist

## Workspace and people

- [ ] Several workspaces per user, with a switcher.
- [ ] Invite one or many, resend, revoke, expiry; guests from outside.
- [ ] Suspend, remove, leave; ownership transfer; reassign the work of someone who left.
- [ ] Workspace deletion with grace period and full export.

## Sign-in

- [ ] MFA with recovery codes, required per workspace; asked again before deletion, keys and billing changes.
- [ ] SAML and OIDC per workspace, domain check, enforcement, emergency access.
- [ ] SCIM: create, change, remove, groups to roles.
- [ ] List and end sessions.

## Billing

- [ ] Plan, seats and next charge visible before confirming.
- [ ] Upgrade now, downgrade at period end, pause, cancel, return.
- [ ] Billing contact apart from the owner; tax id; purchase order number; invoice with payment terms.
- [ ] Failed payment: retries, notices, grace.
- [ ] Usage against limit, warnings before 100%, export.
- [ ] Credits, discounts, custom contracts set by staff, recorded.

## API and events

- [ ] Keys with scope, expiry, last use, shown once; service accounts that outlive employees.
- [ ] Webhooks signed with a timestamp, retries, log, resend, test.
- [ ] Limits per workspace; versions with an end date.

## What large customers ask

- [ ] Audit log with before and after: search, export, stream to their security tool.
- [ ] Session length, allowed networks, region of data, retention setting, legal hold, custom roles.
- [ ] Trust page: report, processing agreement, list of sub-processors.

## Reports

- [ ] Recurring revenue, net retention, failed payments, deferred revenue.
- [ ] Per customer: usage falling, seats unused, renewal date; features used per plan.
- [ ] Errors and speed **per workspace**, not only on average.

## Things v1s commonly miss

- An integration that stops because its maker left.
- The billing contact when the owner has left.
- Invoices for customers who do not pay by card.
- The reason shown when an action is refused to a role.

## Things often over-built

- A permission builder before anyone outgrows four roles.
- Running in several regions before a contract needs it.
- A report builder; export serves first.
- An app store; full white label; several billing currencies on day one.
