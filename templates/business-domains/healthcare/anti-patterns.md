# Healthcare: anti-patterns

The first two groups can kill.

## Wrong patient

- Two records open in two tabs; saving goes to the last one opened.
- Match by phone, or name and birthday alone: twins, families.
- Result filed by name because the number was missing.
- Test patients among real ones.

## Medicines and results

- Allergy as free text: no check sees it. **Empty list shown as "no allergies".**
- Interaction service times out and the screen stays green.
- Dose with no unit, or a trailing zero: 1.0 read as 10.
- Weight from two years ago for a child. One range for all ages.
- "Reviewed" pressed on a page of twenty; critical value sent by email.
- Fifty warnings a day.

## The record

- Time of typing stored as time of the event.
- Copied findings: the amputated foot has a pulse.
- Codes updated, old notes now say something else.
- Approval by a supervisor in bulk.
- A wrong diagnosis that comes back with each import.

## Privacy

- Patient names in logs, traces, web addresses, email subjects, file names.
- Marketing pixels on booking or portal pages: large US fines and lawsuits.
- A teenager's visit on the parent's bill or portal.
- Notices showing the clinic's kind on a lock screen.
- Shared login on the ward computer, because signing in takes a minute.
- AI tools fed with notes without a contract.

## Messages between systems

- Confirmed before saved. Discharge before admission.
- Unknown code dropped. Time zone missing.
- One bad message stops the queue, unseen until Monday.

## Billing and running

- All services tied to the first diagnosis.
- Appeal deadline in nobody's list.
- Codes suggested to earn more: fraud.
- Update during clinic hours; no plan for a day without the system.
- Access of former staff open.
