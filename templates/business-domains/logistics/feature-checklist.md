# Logistics: feature checklist

## Sending

- [ ] Address check with suggestion; override allowed and recorded.
- [ ] Rates side by side with date and all charges.
- [ ] Label in the printer's format; batch printing; free reprint; void with the credit followed.
- [ ] Several parcels in one shipment.
- [ ] Pickup booking; manifest at day end.
- [ ] Rules that choose the carrier; a second one when the first is down.

## Tracking

- [ ] One set of statuses for all carriers.
- [ ] Tracking page in the sender's brand and the receiver's language; the receiver can change day or place on the way.
- [ ] List of parcels that went silent.
- [ ] Webhooks out: signed, retried, with a log.

## Own fleet

- [ ] Routes by window, load and hours; move stops to another driver in the middle of the day.
- [ ] Driver app: offline, big buttons, call through a masked number.
- [ ] Proof by photo, signature or code; reasons for failure.

## Abroad

- [ ] Goods code, origin, true value and plain description per item.
- [ ] Duty and tax shown before purchase; who pays is stated.
- [ ] Forbidden goods per country and service; sanctions screening.

## After

- [ ] Returns with their own tracking; claims with deadlines.
- [ ] Carrier bills matched to parcels.

## Reports

- [ ] On-time share, first-try deliveries, damage and cost by carrier and lane.
- [ ] Billed against quoted; credits and claims outstanding; cash not handed in.
- [ ] Cost of failed deliveries and returns.

## Things v1s commonly miss

- Sizes at creation, so the bill surprises weeks later.
- What happens to a label nobody used.
- A phone number, which couriers need abroad.
- PO boxes and military addresses.
- Dropping a driver's access the day they leave.

## Things often over-built

- An own route solver or own maps.
- Learned arrival times before the simple average is shown.
- All dangerous goods classes; begin with none, then limited quantities.
- Ten carriers before two work fully.
