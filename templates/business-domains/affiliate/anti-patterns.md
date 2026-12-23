# Affiliate: anti-patterns

What an ordinary code review does not see.

## Counting

- A repeated report makes a second sale. The key is **shop plus order number**.
- Report address without signature: anyone writes themselves a sale.
- Click saved after sending on; the queue was full.
- Window counted in days by one part and in seconds by another.
- "Last click" by time received, not by time clicked.
- The click record deleted before the dispute ends.
- A sale without a click, dropped silently. Show it as unmatched.
- One coupon used by several partners.
- An ended coupon still earns by the cookie.
- Commission on tax and shipping, or on the price before discount.

## Fairness

- Terms changed for clicks already made.
- Refusals not shown.
- Pending sum shown large, payable small.
- "Today" in whose zone?
- Figures an hour old called live.
- Approval left to the merchant, who never comes. Approve by time.
- Account closed for "fraud" just before the payout.

## Money

- Paid before the return time ended.
- Refund after payout, nobody notices.
- Clawed back and paid in the same period: only one of them counted.
- Close run on three servers.
- Transfer timed out, sent again.
- Balance as one number that is overwritten.
- Currency changed at the sale and again at the payout, difference unexplained.
- Bank details changed on Friday, paid on Saturday.
- Sums under the minimum kept for ever with no word.
- Fee of the transfer taken without a line.

## Fraud

- Own purchases, or the family's.
- Thousands of clicks, no sale; or few clicks, all sales.
- Sale two seconds after the click: a browser add-on took it over at checkout.
- Ads on the merchant's own name.
- Cookies set by hidden pictures.
- Sign-ups with throwaway addresses where leads are paid.
- A good partner for six months, then a flood. Look at change, not only level.
- Bought, commission paid, returned: always one day after the hold.
- Blocking by one signal alone.

## Links

- An open redirect on your domain.
- The certificate of the tracking domain runs out: every partner's income stops.
- Click id lost on the shop's own redirect.
- Links to a missing page still paid for by the partner's ads.

## Running

- The shop changed its checkout; no reports for a week; no alarm.
- Test orders in the totals.
- "Approve all" at the month's end.
- A new commission by hand with no reason.
