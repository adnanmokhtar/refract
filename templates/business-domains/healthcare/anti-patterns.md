# Healthcare: anti-patterns

What an ordinary code review does not see. The first two groups can kill.

## Wrong patient

- Two records open in two tabs; saving goes to the last one opened.
- Match by phone, or name and birthday alone: twins, families.
- A merge that cannot be undone.
- Result filed by name because the number was missing.
- Search shows name only.
- Test patients among real ones.

## Medicines and results

- Allergy as free text: no check sees it.
- **Empty allergy list shown as "no allergies".**
- Interaction service times out and the screen stays green.
- Dose with no unit, or trailing zero: 1.0 read as 10.
- Weight from two years ago for a child.
- Stopped medicine still renewed by the pharmacy.
- Prescription deleted, not cancelled.
- One range for all ages.
- "Reviewed" pressed on a page of twenty.
- Critical value sent by email.
- Corrected result replaces the first without a word.
- Result for a doctor who left.
- Fifty warnings a day.

## The record

- Signed note edited.
- Time of typing stored as time of the event.
- Copied findings: the amputated foot has a pulse.
- Codes updated, old notes now say something else.
- Approval by a supervisor in bulk.
- A wrong diagnosis that comes back with each import.

## Privacy

- Patient names in logs, traces, addresses, email subjects, crash reports, file names.
- Only changes recorded, not looks.
- Role "doctor" opens all.
- Emergency access nobody checks.
- Real data in test systems.
- Marketing pixels on booking or portal pages: large US fines and lawsuits.
- Teenager's visit in the parent's bill.
- Notices showing the clinic's kind on a lock screen.
- Shared login on the ward computer: because signing in takes a minute. Make it fast.
- AI tools fed with notes without a contract.

## Messages between systems

- Same message handled twice: two results, two charges.
- Confirmed before saved.
- Out of order: discharge before admission.
- Unknown code dropped.
- One bad message stops the queue, unseen until Monday.
- Time zone missing.

## Billing

- Insurance checked at booking, ended by the visit.
- All services tied to the first diagnosis.
- "Rejected" taken as "denied", so never sent again.
- Deadline for appeal in nobody's list.
- Codes suggested to earn more: fraud.

## Running

- Update during clinic hours.
- No plan for a day without the system, and backups never restored.
- Access of former staff open.
