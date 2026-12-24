# GDPR overlay (EU General Data Protection Regulation)

> `/setup-project` appends this to `ai/business-compliance.md` when GDPR is in the project's constraints (Phase 4.4b.1). Law checked 2026-12.

## Scope

Applies to personal data of people in the EU/EEA, wherever the company sits. Personal data is anything that identifies a person alone or combined: name, email, IP address, device id, location. The UK runs its own near-identical regime.

**Not law yet (2026-12):** the EU Digital Omnibus (2025/0360) would give 96 hours for breach reports and report high-risk breaches only. The Council has a position, Parliament does not. Build to 72 hours.

## Lawful basis (Art. 6)

One per activity, written down: consent, contract, legal obligation, vital interests, public task, or legitimate interests with a written balancing test. Health, biometric, genetic, religious, political, union and sexual data (Art. 9) need a further ground, usually explicit consent; legitimate interests never covers them.

## Rights: each needs a working path

- **Access** (15), **correction** (16), **erasure** (17), **restriction** (18), **a machine-readable copy** (20), **objection** (21, absolute for marketing), **no solely automated decision with legal effect** (22).
- Answer within **one month**, two more for a complex request if you say so within the first.
- Erasure yields to legal retention: keep the invoice, mask the rest. It reaches replicas, search, analytics, processors and, on a stated cycle, backups. A soft delete is not erasure.

## Data handling

- Collect only what the purpose needs. Every type has a retention period and a job that enforces it.
- Encrypt in transit and at rest; pseudonymise analytics and test data. A pseudonym is still personal data.
- **Leaving the EEA** needs an adequacy decision, standard clauses with a transfer assessment, or binding corporate rules. The US counts as adequate only for companies on the Data Privacy Framework; it stands, with an appeal pending (C-703/25 P).

## Consent and disclosure

- No tracking cookie, pixel or SDK before consent. Refusing is as easy as accepting. Store the time and the notice version; withdrawal stops the tracking.
- The notice names the controller, purpose and basis, retention, recipients, rights and the complaint authority.
- A processing agreement (Art. 28) with every processor: host, mail, analytics, payment, AI.

## Records and breaches

- A record of processing (Art. 30): the under-250-staff exemption rarely applies, because regular processing is excluded from it.
- **Breach**: tell the authority within **72 hours of becoming aware**, unless risk is unlikely; tell people without undue delay when risk is high. Log every breach, reported or not. Loss and accidental disclosure count.

## When more is needed

- **Impact assessment (Art. 35) before start**: automated decisions with serious effect, special data at scale, monitoring public areas; new technology is a sign.
- **Data protection officer**: a public body, or core work that monitors people or handles special data at scale. Not someone who decides the processing.

## Anti-patterns (look compliant, fail GDPR)

- Pre-ticked boxes, or "by using this service you consent".
- A banner that blocks nothing: open a private window and read the network tab before clicking.
- "Legitimate interests" for everything, with no test written.
- Upload tables and exports nobody lists; logs and error reports with emails in them.
- Erasure from the main database only.
- A new vendor with no processing agreement or transfer ground.

## Cross-references

`pci-dss.md` for cards. `hipaa.md` for US health data: GDPR grants erasure, US law forbids destroying the record; settle it per country under Art. 17(3)(b). `ccpa.md` and `iso-27001.md` are planned, not shipped. Authority: edpb.europa.eu.
