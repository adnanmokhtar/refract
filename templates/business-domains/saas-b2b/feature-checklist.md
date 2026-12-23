# SaaS B2B: feature checklist

## Workspace and people

- [ ] Several workspaces per user, with a switcher.
- [ ] Invite one or many, resend, revoke, expiry.
- [ ] Owner, admin, member, viewer; guests from outside.
- [ ] Suspend, remove, leave; ownership transfer.
- [ ] Reassign the work of someone who left.
- [ ] Workspace deletion with grace period and full export.

## Sign-in

- [ ] Password, Google, Microsoft; passkeys.
- [ ] MFA with recovery codes, required per workspace; asked again before deletion, keys and billing changes.
- [ ] List and end sessions.
- [ ] SAML and OIDC per workspace, domain check, enforcement, emergency access.
- [ ] SCIM: create, change, remove, groups to roles.

## Billing

- [ ] Plan, seats and next charge visible before confirming.
- [ ] Upgrade now, downgrade at period end, pause, cancel, return.
- [ ] Billing contact apart from the owner; tax id; purchase order number.
- [ ] Card and bank debit; invoice with payment terms.
- [ ] Failed payment: retries, notices, grace.
- [ ] Usage against limit, warnings at 80% and 100%, export.
- [ ] Credits, discounts, custom contracts set by staff, recorded.

## API and events

- [ ] Keys with scope, expiry, last use, shown once.
- [ ] Service accounts that outlive employees.
- [ ] Webhooks signed with a timestamp, retries, log, resend, test.
- [ ] Limits per workspace; versions with an end date.

## What large customers ask

- [ ] Audit log: search, export, stream to their security tool.
- [ ] Session length, allowed networks, region of data.
- [ ] Retention setting, legal hold.
- [ ] Custom roles.
- [ ] Trust page: report, processing agreement, list of sub-processors.

## Inside the company

- [ ] Support access with reason, time limit and record.
- [ ] Feature switches per workspace.
- [ ] Recurring revenue, retention, usage decline per customer.

## Things v1s commonly miss

- Removing a member ends their sessions and personal keys.
- Over the limit after a downgrade.
- Password reset still working with single sign-on enforced.
- An integration that stops because its maker left.
- The billing contact when the owner has left.
- Before and after in the audit log.
- Invoices for customers who do not pay by card.
- A real deletion after the grace period.
- Every action offered to the wrong role with no reason why it is refused.

## Things often over-built

- A permission builder before anyone outgrows four roles.
- Running in several regions before a contract needs it.
- A report builder; export serves first.
- Parent and child organisations; an app store; full white label.
- Several billing currencies on day one.
