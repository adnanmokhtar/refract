# On-demand: core flows

## Ask, match, do

Place → quote → accept → search → offer → accepted → to pickup → arrived → in progress → done → charge → rate.

- **The accepted quote is the price.** It changes only for a stated reason: route changed by the customer, waiting, tolls. A quote expires within a minute or two.
- One worker per request, and one request per worker unless batched. Accepting is one atomic step: the first wins, the second is told at once.
- An offer dies after seconds, and as soon as the customer cancels. A worker who declined is not asked again for it.
- Widening the search changes the arrival time: tell the customer.
- No worker in the time limit: end it, release the card hold, say so.

**The phone loses signal.** Each step is stored on it and sent later with its own key and time; the server orders them. A trip must be able to end without a network.

## Location

Sent often on a trip, rarely while waiting, **never off shift**. The customer sees it only from acceptance to the end. After that it is coarsened or deleted on a schedule.

## Cancel

| When | Customer | Worker |
|---|---|---|
| Before acceptance | free | |
| Shortly after | free for a stated time | |
| Later, or worker arrived | fee | gets paid from it |
| No-show after the wait | fee | paid; needs place and time as proof |
| During the trip | part fare, plus the fee | paid for the part |
| By the worker | free, searched again | recorded, unless for safety |
| By the platform | free | paid if already on the way |

The fee is shown before the order.

## Money

Hold at request → charge at the end → tip added later → earnings → payout.

- If the final charge fails, **the worker is still paid**. It is the platform's debt to collect.
- The worker sees every part: base, time, distance, extra, tip, fee, deductions.
- A refund to the customer does not take the worker's pay unless the worker was at fault, with a reason.
- In cash markets the worker holds the platform's share: a negative balance with a limit.

## Worker joins and stays

Identity → licence → vehicle and insurance → background check → bank and tax number → contract → first trip. **An expired paper takes the worker offline that day**, after warnings. Identity copies are deleted after the check.

## Deactivate

Stop work → reason and evidence → appeal to a person by a deadline → decision. Safety cases stop at once and are reviewed after.

## Delivery

Pick up (right order, right count) → drop → proof. Nobody home: call, wait, then the rule for that type: leave, return, or destroy food. Alcohol and medicine need a check of age or name, and otherwise come back.

## Safety

SOS goes to a person with place, trip and both people. No bot. Records are frozen, and nobody involved can edit them.

## Cannot be undone

A trip done · food handed over · a passenger's experience · a paid instant payout · a place shown to the wrong person.

## Must be safe to repeat

Request · accept · cancel · complete · charge · tip · payout · each queued step from a phone.
