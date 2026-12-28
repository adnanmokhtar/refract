# Healthcare: glossary

Care for patients: record, order, prescribe, bill. Only booking visits: `booking` plus health privacy. Paying the bills: `insurance`.

## Entities

| Entity | What gets missed |
|---|---|
| **Patient** | found by several facts together. Merging can be undone. States: active, merged, deceased |
| **Record number (MRN)** | one per organisation, never used again |
| **Clinician** | licence, country or state, right to prescribe: each with an end date |
| **Encounter** | one contact; everything done hangs on it |
| **Note** | a legal document once signed; then only addenda |
| **Allergy** | substance, reaction, severity, who said it. **"None known" and "not asked" differ** |
| **Result** | value, unit, range **for this person**: preliminary, final, corrected |
| **Medication list** | what they really take, from all sources |
| **Consent** | for what, to whom, until when |
| **Coverage** | may change between booking and visit |
| **Claim** | sent, rejected, accepted, paid, denied, appealed |
| **Referral** | open until the answer was **read** |

## Do not confuse

- **Allergy / intolerance**: danger; unpleasant. Mixing them makes people ignore warnings.
- **Ordered / given / taken**: three facts.
- **Refill / renewal**: left on the old one; a new decision.
- **Eligible / authorised / paid**: insured; this service allowed; money came.
- **Rejected / denied claim**: never arrived, send again; refused, appeal.
- **Treating / billing / supervising clinician.**
- **Sex for clinical use / gender / legal sex**: ranges and doses; address; papers.
- **Encounter / episode**: one visit; a whole pregnancy.

## Codes

Diagnosis ICD-10 (ICD-11 in some countries), procedures by country (CPT in the US), tests LOINC, findings SNOMED CT, medicines RxNorm or local. **Keep code, system, version and the words shown.** Units travel with the value.

## Shapes

One practice · a group with one record · a hospital with many systems · software for many practices. **In the last, the same person in two practices is two records**, joined only by consent or law.
