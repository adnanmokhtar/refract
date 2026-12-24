---
name: feature-flag
description: "Pattern: feature flags behind one typed door, with a safe default, one answer per request, and a removal date"
kind: ai-pattern
---

# Pattern: feature flag

**Use it** to ship code before it is switched on, to open it step by step, to try it with some customers, or to switch off a risky path fast. **Not** for permission, plans, law or anything security rests on, and not when a plain deploy and a quick way back do the job.

```ts
// The list. One file, checked in; the service holds only the on/off state.
export const flags = {
  "checkout.new-cart": { kind: "release", owner: "team-checkout", ends: "2027-02-01", default: false },
  "payments.new-gateway": { kind: "off-switch", owner: "team-payments", ends: null, default: false },  // false = the old, known gateway
} as const satisfies Record<string, FlagSpec>;
export type FlagKey = keyof typeof flags;               // a wrong key does not compile

// The only file that knows the vendor.
export class Flags {
  constructor(private vendor: VendorClient, private lastKnown: LastKnownStore) {}

  isOn(key: FlagKey, who: { tenantId: string; userId?: string }): boolean {
    const r = this.vendor.detail(key, who, flags[key].default);
    if (!r.isDefault) return r.value;
    metrics.inc("flag.default_used", { key });          // alert: the service is down and nobody would notice
    return this.lastKnown.global(key) ?? flags[key].default;   // an off switch stays off after a restart
  }
}

// One answer per request, asked when first needed.
export function flagsFor(who: Who) {
  const seen = new Map<FlagKey, boolean>();
  return (key: FlagKey) => {
    if (!seen.has(key)) seen.set(key, flagService.isOn(key, who));
    return seen.get(key)!;
  };
}

// Use: permission first, always. The flag only chooses the way.
await requirePermission(session, "orders.create");
const newCart = ctx.flag("checkout.new-cart");
const order = newCart ? await cartV2.place(input) : await cartV1.place(input);
await queue.add("price-order", { orderId: order.id, newCart });      // the job does not ask again
```

At start-up wait for the first load, with a limit (`THR-RES-TIMEOUT`), then start with last known values.

## From start to end

1. Make the entry, ship the code with the flag off, test both ways.
2. Your own team, then one friendly customer, then the steps. Write what you will look at, and which number stops it.
3. At 100 percent, book the removal. In that change delete the old branch, the `if`, its tests and the entry. Delete the key at the vendor when no running version asks for it, old mobile apps too.

## The choices

- **Which service.** Few flags and no steps: a table or a file is enough. For groups and steps take a vendor or a self-hosted one, behind OpenFeature or your own door, so changing it is one file. Not two at once.
- **Server or browser.** Decide on the server and send the answer with the page. If the browser decides too, the page flickers and the two can differ.
- **Whole tenants or users.** When one user's new screen writes what a colleague's old screen reads, switch the whole tenant.
- **Changing the database under a flag.** Add first, write both, read by flag, remove last (`ai/patterns/migrations.md`).
- **Two flags in one place.** Four ways to test. Name the ones that may not meet, or join them.

## What goes wrong

| Seen | What it does |
|---|---|
| `if (flag("admin-panel"))` as the only check | a wrong click opens it to everybody |
| default is the new code | the vendor's outage is your 100 percent release |
| both branches the same | a dead flag nobody dares to remove |
| off after a week on | orders made the new way cannot be opened |

Rule: `.claude/rules/flag-discipline.md`.
