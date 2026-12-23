# On-demand: anti-patterns

What an ordinary code review does not see.

## Matching

- Nearest by straight line: across the river, 25 minutes away. Use travel time.
- Two workers accept the same request.
- An offer still open after the customer cancelled.
- The same request offered again to who just declined.
- "Online" from a phone that lost signal ten minutes ago.
- A worker finishing another trip counted as free, or never counted.

## Price

- The multiplier read at the end, not fixed at acceptance.
- A cap that depends on someone remembering the storm.
- Minimum fare, waiting or cleaning fee first seen on the receipt.
- A cancel fee charged when the worker or platform cancelled.
- Fare and earnings computed by two codes that round differently.

## Trip

- Events trusted in arrival order: "completed" comes before "arrived". Keep device time and server time.
- "Completed" pressed far from the drop-off.
- GPS jitter paid as distance, or a parked car seen as moving.
- No end for a trip whose phone died.
- Distance taken from the worker's app without a check.
- Two apps, two trips, one late customer.

## Workers

- Removal by a score, with no person and no reason.
- Punishing declines: unfair, and in many places evidence of employment.
- A rating shown so the worker knows who gave it.
- Bad ratings for the restaurant's delay or for traffic.
- A bonus just out of reach because offers slow down near the target.
- Papers checked at joining only. A shared account driven by someone else: ask for a selfie now and then.

## Money

- Worker unpaid because the customer's card failed.
- Instant payout, then a refund for fault: the money is gone.
- Cash trips with no limit on what the worker owes.
- Refunds given at once to a customer who claims every week.
- Tips mixed into platform income.

## Safety and privacy

- Live location of idle or off-duty workers.
- Real phone numbers and full address left in the history.
- A trip link that never expires.
- SOS that opens a ticket form.
- Women, or some districts, treated worse and nobody measuring it.
- Exact routes kept for ever.

## Use

- Small buttons for someone on a bike in the rain.
- A battery empty by noon.
- So many notifications that the offer is missed.
