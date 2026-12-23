# SaaS B2B: core flows

## Sign up

Register → verify email → create workspace → first person is owner → trial or free plan → first useful result.

If the email's domain already has a workspace, offer to ask for access; never join them or reveal the member list without approval.

## Invite

Invite with a role → link by mail → sign in as **that email** → member. A person may only grant what they hold. Decide what happens when seats are full: block, or add and bill. Say which before sending.

## Roles

- There is always one owner. The last owner cannot leave, be removed or be demoted. A transfer needs the new owner to accept.
- A change takes effect on open sessions and keys, not at the next login.

## Buy, change, pay

- The payment provider's webhook sets the subscription's state, not the return from checkout.
- Upgrade: now, with the difference charged. Downgrade: at period end. **Over the new limit?** Write the rule: block new items and keep the old readable is the usual one. Never delete the customer's data.
- Card fails: retries, mail to the billing contact, a grace period with notice, then read-only, then closed. Not a sudden lock.
- Large customers pay by invoice in 30 or 60 days with a purchase order number. They have no card to retry.
- Finalised invoices are not edited. Correct by credit note.

## Meter usage

Event with a key → counted once, by server time → totals → invoice. Decide the time zone of the period, what happens to late events, and stop or bill at the limit. The customer sees the count before the invoice does.

## Leave

Cancel → access until the period ends → export → grace period → real deletion, backups on their own cycle. Coming back within the grace period restores all.

## Single sign-on

Verify the domain → connect → test with one person → enforce. Enforcing closes password login **and** password reset. Keep one emergency way in, watched. Certificates expire: warn before.

With SCIM the customer's directory is in charge: a person removed there loses sessions and personal keys at once. Their work stays with the workspace.

## Support access

Staff open a customer's workspace with a reason, for a limited time, read-only by default. The customer can see that it happened.

## Cannot be undone

Workspace deletion after grace · a finalised invoice · a key shown once · an event already sent to the customer's systems · data copied out by a member before removal.

## Must be safe to repeat

Create workspace · accept invitation · subscribe · record usage · provider webhooks · SCIM calls.
