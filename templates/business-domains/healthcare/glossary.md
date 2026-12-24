# Healthcare: glossary

Care for patients: record, order, prescribe, bill. If it only books visits, it is `booking` plus health privacy. If it pays the bills, it is `insurance`.

## Entities and their states

| Entity | What to know | States |
|---|---|---|
| **Patient** | one person, found by several facts together. Merging can be undone | active, merged, deceased |
| **Record number (MRN)** | one per organisation, never used again | |
| **Clinician** | licence, country or state, right to prescribe, end dates | active, suspended |
| **Encounter** | one contact; everything done hangs on it | planned, arrived, in progress, finished, cancelled |
| **Note** | a legal document once signed | draft, signed, with addenda |
| **Problem / diagnosis** | long-term list; reason for this visit | active, resolved |
| **Allergy** | substance, reaction, severity, who said it. **"None known" and "not asked" differ** | active, refuted |
| **Order** | please do this | draft, signed, sent, done, cancelled |
| **Result** | value, unit, range **for this person** | preliminary, final, corrected |
| **Prescription** | an order to a pharmacy | signed, sent, dispensed, cancelled |
| **Medication list** | what they really take, from all sources | active, stopped |
| **Consent** | for what, to whom, until when | given, withdrawn, expired |
| **Coverage** | may change between booking and visit | active, ended |
| **Claim** | the bill to the insurer | sent, rejected, accepted, paid, denied, appealed |
| **Referral** | open until the answer was **read** | sent, booked, seen, closed |

## Do not confuse

- **Allergy / intolerance**: danger; unpleasant. Mixing them makes people ignore warnings.
- **Correct / addend / delete**: signed notes only get additions.
- **Ordered / given / taken**: three facts.
- **Refill / renewal**: left on the old one; a new decision.
- **Eligible / authorised / paid**: insured; this service allowed; money came.
- **Treating / billing / supervising clinician**.
- **Sex for clinical use / gender / legal sex**: ranges and doses; address; papers.
- **Preliminary / final / corrected result**: a corrected one must reach whoever acted on the first.
- **Encounter / episode**: one visit; a whole pregnancy.
- **Unknown / no**: never the same.

## Codes

Diagnosis ICD-10 (ICD-11 in some countries), procedures by country (CPT in the US), tests LOINC, findings SNOMED CT, medicines RxNorm or local. **Keep code, system, version and the words shown.** Exchange: HL7 v2 inside hospitals, FHIR for new links, DICOM for images. Units travel with the value.

## Shapes

One practice · a group with one record · a hospital with many systems · software for many practices. **In the last, the same person in two practices is two records**, joined only by consent or law.
