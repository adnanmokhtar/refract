# On-demand: glossary

Someone asks for a ride, a delivery or a job **now**; a nearby worker is found, does it and is paid.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Customer** | asks and pays | active, suspended |
| **Worker** (driver, courier) | the neutral word: the law of the place decides employee or contractor | applied, checked, approved, active, deactivated, reinstated |
| **Availability** | separate from the account | offline, online, on offer, on trip |
| **Document** | licence, insurance, permit, criminal record. **Each has an expiry that stops work** | in review, valid, expired, refused |
| **Quote** | a price with parts and a short life | shown, accepted, expired |
| **Request** | what the customer wants. May end with no worker found | created, matching, matched, unmatched, cancelled |
| **Offer** | one request shown to one worker for a few seconds | offered, accepted, declined, timed out |
| **Trip / job** | the work itself | to pickup, arrived, in progress, at drop-off, completed; cancelled by customer, worker or system |
| **Location ping** | one point in time | kept short, then coarsened or deleted |
| **Proof of delivery** | photo, code, signature, age check | captured, accepted, contested |
| **Earnings** | the worker's money per trip, in parts | accrued, ready, paid, adjusted |
| **Payout** | many earnings in one transfer | started, in transit, paid, failed |
| **Tip** | from the customer, all of it the worker's | |
| **Bonus** | from the platform, for reaching a target | |
| **Deactivation** | always with a reason and an appeal | issued, appealed, upheld, reversed |
| **Incident** | crash, harm, SOS. Never an ordinary ticket | open, responding, closed |

## Do not confuse

- **Request / quote / trip**: a wish; a price; work that started. Count them apart.
- **Fare / earnings / payout**: what the customer pays; what this trip gives the worker; what reached the bank.
- **Offer / assignment**: may be refused; accepted.
- **Acceptance / completion rate**: offers taken; accepted trips finished.
- **Arrival at pickup / arrival at destination**: two times, both promised.
- **Surge / bonus**: the customer pays more; the platform pays more.
- **Cancel / no-show**: someone ended it; the worker came and waited and nobody was there. Different fees, different fault.
- **Suspended / deactivated**: for now, while checking; removed.
- **Zone / service area / restricted area**: for pricing; where you work at all; where you may not stop.

## Insurance periods (US rides)

0: app off, the worker's own cover. 1: online, waiting. 2: on the way to pickup. 3: passenger or goods on board. Cover changes at each step, so the trip's state times are **legal evidence**.

## Shapes

One platform with cities as working units; dispatch software sold to shops (a wall per shop); an own fleet with outside fleets behind it.
