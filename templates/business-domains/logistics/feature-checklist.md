# Logistics: feature checklist

## Sending

- [ ] Address check with suggestion; override allowed and recorded.
- [ ] Rates side by side with date and all charges.
- [ ] Label in the printer's format; batch printing; free reprint.
- [ ] Several parcels in one shipment.
- [ ] Void, with the credit followed.
- [ ] Pickup booking; manifest at day end.
- [ ] Rules that choose the carrier; a second one when the first is down.

## Tracking

- [ ] One set of statuses for all carriers.
- [ ] Tracking page in the sender's brand and the receiver's language.
- [ ] Messages for out for delivery, delivered, problem.
- [ ] List of parcels that went silent.
- [ ] Webhooks out: signed, retried, with a log.

## Own fleet

- [ ] Routes by window, load and hours; drag to change.
- [ ] Driver app: offline, big buttons, navigation, call through a masked number.
- [ ] Proof by photo, signature or code; reasons for failure.
- [ ] Vehicle check before the start.
- [ ] Move stops to another driver in the middle of the day.
- [ ] Cash and parcel count at the end.

## Abroad

- [ ] Goods code, origin, true value and plain description per item.
- [ ] Duty and tax shown before purchase; who pays is stated.
- [ ] Forbidden goods per country and service.
- [ ] Sanctions screening.

## After

- [ ] Returns with their own tracking.
- [ ] Claims with deadlines.
- [ ] Carrier bills matched to parcels.
- [ ] On-time, damage and cost by carrier and lane.

## Things v1s commonly miss

- Sizes at creation, so the bill surprises weeks later.
- Part deliveries of several parcels.
- Repeated and late events.
- What happens to a label nobody used.
- Weekends, holidays and cut-off times in the promise.
- A parcel nobody has scanned for a week.
- The receiver changing the address on the way.
- Cost of failed deliveries and returns.
- A phone number, which couriers need abroad.
- Dropping a driver's access the day they leave.
- PO boxes and military addresses.
- Carrier bill corrections.

## Things often over-built

- An own route solver or own maps. Buy or use an open one.
- Learned arrival times before the simple average is shown.
- Drones, lockers of your own.
- All dangerous goods classes; begin with none, then limited quantities.
- Cold-chain sensors without cold goods.
- Ten carriers before two work fully.
