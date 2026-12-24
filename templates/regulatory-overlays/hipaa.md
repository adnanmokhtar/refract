# HIPAA overlay (US Health Insurance Portability and Accountability Act)

> `/setup-project` appends this to `ai/business-compliance.md` when HIPAA is in the project's constraints (Phase 4.4b.1). Text: 45 CFR Parts 160, 162, 164. Checked 2026-12.

## What is changing

- **Privacy Rule, final, published 2026-11-19**: comply by mid July 2027. Copies to patients within **15 days** instead of 30 (one 30-day extension stays), posted fees, no notarised or wet signature demanded, no more written acknowledgment of the notice. Agreements with business associates follow by January 2028.
- **Security Rule, still a proposal** (January 2025): would require MFA and encryption outright. The agency now plans final action for July 2027 at the earliest. The table below is the law today.
- **The 2024 reproductive-health rule was struck down nationwide** (June 2025).

## Scope: settle this before the schema

- **Covered entity**: a provider who bills electronically, a health plan, a clearinghouse.
- **Business associate**: anyone handling PHI for one, and **their subcontractors too**. Directly liable. Most health software is here.
- Neither: a consumer health or fitness app. The FTC breach rule and state health-privacy laws apply instead.

**PHI** is health information that can be tied to a person, held by those two. State law that is stricter stands. Substance-use records follow 42 CFR Part 2 as well.

## The 18 identifiers (§164.514(b)(2))

One list for three jobs: what PHI is, what to strip, how to tag columns.

names · places smaller than a state · all dates about the person except the year, and ages over 89 · phone · fax · email · social security number · record number · health-plan number · account number · licence number · vehicle ids · device ids · web addresses · IP addresses · biometrics · face photos · **any other unique code**. The last catches a stable `patient_uuid` given to someone who holds the mapping.

## Minimum necessary (§164.502(b))

- Reads are shaped per role: billing sees the charge, not the note.
- No engineer holds standing access to live PHI: time-boxed, justified, logged.
- Analytics runs on a de-identified copy.
- It does not limit treatment, the patient's own access, or what law requires. Blocking a clinician is its own harm.

## Technical safeguards (§164.312)

"Addressable" means do it, or write why not **and** do an equivalent. Neither is a finding.

| Spec | Status | In the code |
|---|---|---|
| Unique user (a)(2)(i) | **Required** | no shared logins; a service carries the person into the log |
| Emergency access (a)(2)(ii) | **Required** | a break-glass path that is logged and reviewed |
| Automatic logoff (a)(2)(iii) | Addressable | enforced by the server |
| Encryption at rest (a)(2)(iv) | Addressable | treat as required: see below |
| Audit controls (b) | **Required** | you choose how, you prove it works |
| Integrity (c)(2) | Addressable | versions, append-only history, checksums |
| Authentication (d) | **Required** | MFA is expected |
| Transmission (e)(2) | Addressable | TLS 1.2 or later, between services too |

Also required (§164.308): a written **risk analysis of the whole organisation**, kept up to date, and backup, recovery and emergency plans.

## Encryption buys the safe harbour

Losing properly encrypted PHI is **not a reportable breach**, unless the key went with it. So keep keys in a managed service, apart from whoever runs the data. Disk encryption stops theft of the disk, not a stolen login: encrypt the most sensitive columns too. A host that stores ciphertext without the key is still a business associate.

## Audit log

- **Log every read, not only writes**: who, which patient, what, when, where from, by which path, allowed or not. Snooping leaves no other trace.
- Break-glass records the reason and goes to a review queue with an owner.
- Direct database sessions, exports and reports count.
- Look for it: same surname, famous patients, no care relationship, unusual volume.
- **Keep 6 years.** The rule names no period for logs; its documentation (§164.316) and the accounting of disclosures (§164.528) reach back 6. State record laws may ask for more.

## Business associate agreements

- With every vendor that touches PHI, and theirs with their subcontractors. Only pure transport is exempt.
- Vendors cover certain plans, modes and services. Outside those you have no agreement.
- No body certifies "HIPAA compliant". The signed agreement and your risk analysis are the proof.
- Keep the list in the repo: vendor, data, mode, date, owner. A new destination is checked against it in review.

## Breach notification (§164.400 to 414)

- An improper use of unsecured PHI **is presumed a breach** unless a written four-factor assessment shows low risk: what data, who got it, whether it was seen, what was done. Keep it either way.
- The clock starts when anyone **knew or should have known**.
- People: without delay, 60 days at most. HHS: the same for 500 or more, else yearly within 60 days of year end. Press: 500 or more in one state.
- An associate tells the covered entity within 60 days, and the contract usually says 24 to 72 hours.

## De-identification (§164.514)

- **Safe Harbor**: remove all 18 and know of no way back. Year only; ages over 89 become 90+; three ZIP digits, `000` where 20,000 people or fewer share them. A date shift alone does not qualify. Free text is where it fails.
- **Expert determination**: a qualified person documents that risk is very small, for one dataset and recipient.
- **Limited data set** keeps dates and ZIP, is still PHI, only for research, public health or operations, under a data use agreement.

## Patients and disclosure

- **Authorization** (§164.508) for marketing, sale, psychotherapy notes and any use outside care, payment and operations: a record with scope, recipient, expiry and revocation, never a flag.
- **Access** is a product feature with a deadline. **Amendment** adds; it does not delete. **HIPAA gives no right to erasure.** Disclosures outside care, payment and operations are recorded as they happen.
- Trackers on logged-in patient pages disclose PHI to the vendor. The part of the guidance about public pages was struck down in 2024.
- No residency rule, but customers' contracts often say US only. Access from abroad counts.

## In the code

**Never**: PHI in URLs, logs, error reports, analytics, session replay, tickets or chat · in prompts without an agreement and no retention · live PHI in staging, seeds or demos · a delete that destroys a clinical record · unencrypted email or SMS, unless the patient chose it, and never the reason for a visit.

**Always**: check the care relationship in the query · an event per read on every path · PHI columns tagged once, used by the scrubber, export and de-identifier · tests for dates, ages, ZIP and free text · encrypted backups with a tried restore.

## Anti-patterns (look compliant, fail HIPAA)

- Logging only changes.
- "Encrypted at rest" while the warehouse, exports, index and queue are not.
- A pixel or replay script on the portal, added through a tag manager.
- Dropping the name column and calling it de-identified.
- An agreement with the vendor on a plan it does not cover.
- Break-glass nobody reviews.
- Engineers reading charts to debug.
- A risk analysis done once, or a penetration test in its place.
- Planning for 60 days when the contract says 24 hours.

## Cross-references

`soc2.md`, `pci-dss.md` (card and chart are separate regimes), `gdpr.md` (erasure against retention, settle per country). `nphies.md` for Saudi products, `ferpa.md`, `ccpa.md`, `iso-27001.md` are planned, not shipped. The wider US picture (42 CFR Part 2, information blocking, prescribing, devices) is in `templates/business-domains/healthcare/compliance.md`. The export and delete pattern of `templates/domains/compliance/` is GDPR-shaped: never use it on clinical records. Authority: hhs.gov/hipaa, NIST SP 800-66 Rev. 2.
