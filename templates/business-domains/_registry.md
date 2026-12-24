# Business-domain registry

The list of business kinds `/setup-project` knows. Phase 2 matches a project against the words below, Phase 4.4b takes the overlay hints. A domain says **what** the product is, not how it is built.

## Registry

| Key | Summary | Regulatory overlay hints |
|---|---|---|
| `affiliate` | Referral, partner and commission tracking | GDPR, CCPA |
| `booking` | Appointments, reservations, stays | GDPR, CCPA, regional health/wellness rules |
| `content` | Publishing, CMS, media, newsletters | GDPR, CCPA, copyright/DMCA, COPPA (if minors) |
| `ecommerce` | One seller's store: cart, checkout, fulfilment | PCI-DSS, GDPR, CCPA, regional consumer protection |
| `fintech` | Accounts, wallets, transfers, lending | PCI-DSS, KYC/AML, SOC2, regional (SAMA, MAS, FCA, etc.) |
| `healthcare` | Patient records, clinics, telehealth | HIPAA, GDPR, NPHIES, SCFHS, MOH-SA, CBAHI, regional |
| `insurance` | Policies, claims, underwriting | NAIC, GDPR, regional (CCHI, SAMA, etc.) |
| `lms` | Courses, enrolment, assessment | FERPA, COPPA, GDPR |
| `logistics` | Shipping, carriers, last mile, warehouses | GDPR, regional transport regulations |
| `marketplace` | Many sellers, one checkout | PCI-DSS (if payments), GDPR, CCPA, ZATCA (KSA e-invoicing) |
| `on-demand` | A worker sent now: rides, delivery, tasks | GDPR, CCPA, labor classification, regional |
| `real-estate` | Listings, deals, letting | GDPR, fair housing, regional title regulations |
| `restaurant-pos` | Till, kitchen, tables, online orders | PCI-DSS, food-safety, regional |
| `saas-b2b` | Software sold to firms, per workspace | SOC2, ISO-27001, GDPR, CCPA, HIPAA (vertical) |
| `social` | Networks, communities, user posts | GDPR, CCPA, COPPA, DSA, content moderation |

Overlay files exist for GDPR, HIPAA, PCI-DSS and SOC2 (`../regulatory-overlays/`). The other names are covered in the domain's `compliance.md`.

## Words that name a domain

A signal is an entity, route, folder or package from the row. Words many products share (`User`, `Order`, `Customer`, `Payment`, `stripe`, maps, chat) count only beside others from the same row.

| Key | Entities | Routes and folders | Packages | Look again if |
|---|---|---|---|---|
| `affiliate` | Affiliate, Publisher, Program, Click, Conversion, Attribution, Postback | `/r/[code]`, `/postback`, `clicks/`, `conversions/` | everflow, tapfiliate, partnerstack, impact, awin, appsflyer | sellers are paid for goods: `marketplace` |
| `booking` | Appointment, Slot, Availability, WorkingHours, NoShow, WaitList, BlackoutPeriod | `/book`, `/availability`, `appointments/` | rrule, fullcalendar, cal.com, node-ical, nylas | patients' notes are kept: `healthcare` too |
| `content` | Article, Author, Revision, Newsletter, Subscriber, Publication, Section | `editorial/`, `/feed.xml`, `/author/`, `/admin/revisions` | ghost, strapi, sanity, contentful, wordpress, payload, tiptap | anyone may post: `social` |
| `ecommerce` | Cart, CartItem, Variant, Coupon, Shipment, Refund, Wishlist | `/cart`, `/checkout`, `catalog/`, `products/` | medusa, vendure, saleor, bagisto, magento, shopify-api | Seller, Commission, Payout: `marketplace` |
| `fintech` | LedgerEntry, Posting, Wallet, Transfer, KYC, SanctionsHit, Hold, FxRate | `ledger/`, `transfers/`, `aml/`, `kyc/`, `/statement` | plaid, marqeta, lithic, dwolla, unit, sumsub, dinero.js | only takes card payments: not fintech |
| `healthcare` | Patient, Encounter, Diagnosis, Prescription, LabResult, Allergy, MRN | `chart/`, `encounters/`, `labs/`, `/eprescribe` | fhir, hl7, redox, surescripts, dosespot, icd-10 | only appointment times: `booking` |
| `insurance` | Policy, Policyholder, Premium, Claim, Underwriter, Endorsement, Deductible | `policies/`, `underwriting/`, `/claim/file` | guidewire, duck-creek, socotra, verisk | `Policy` is an access rule: ignore it |
| `lms` | Course, Lesson, Enrollment, Quiz, QuizAttempt, Certificate, Cohort | `courses/`, `lessons/`, `gradebook/`, `/learn` | scorm, xapi, moodle, tutor-lms, learnpress, proctorio | |
| `logistics` | Parcel, Carrier, Label, TrackingEvent, Manifest, Hub, Pickup | `/track/[number]`, `labels/`, `manifests/`, `rates/` | easypost, shippo, shipengine, aftership, aramex, dhl | only a shop's own shipping: `ecommerce` |
| `marketplace` | Seller, Vendor, Suborder, Commission, Payout, CommissionRule, Reserve | `seller/`, `vendor/`, `payouts/`, `/sellers/apply` | stripe-connect, mangopay, adyen-marketpay, hyperwallet, tipalti | one seller: `ecommerce` |
| `on-demand` | Driver, Courier, Ride, Trip, Match, Surge, LocationUpdate, ETA | `dispatch/`, `rides/`, `tracking/`, `surge/`, `sos/` | h3-js, osrm, valhalla, redis-geo, checkr | time chosen days ahead: `booking`; routes planned ahead: `logistics` |
| `real-estate` | Listing, Property, Viewing, Offer, Brokerage, Lease, Landlord, MLS | `properties/`, `mls-sync/`, `/tour/book`, `/offers` | simplyrets, spark-api, rets-client, dotloop | nights are sold: `booking` |
| `restaurant-pos` | MenuItem, Modifier, Table, KDSTicket, Course, Tip, Void, Shift | `pos/`, `kds/`, `floorplan/`, `end-of-day/` | escpos, star-micronics, stripe-terminal, toast, sunmi | till in a shop: `ecommerce` |
| `saas-b2b` | Workspace, Organization, Member, Invitation, Seat, Plan, AuditLog, SAMLConfig | `workspaces/`, `/settings/billing`, `members/`, `/admin/sso` | workos, clerk, chargebee, paddle, lago, orb | often stands **beside** another: what do the customers run on it? |
| `social` | Follow, Feed, Reaction, Repost, Mention, Mute, Report, Hashtag | `feed/`, `followers/`, `explore/`, `moderation/` | getstream, web-push, mediasoup, ably | only comments under articles: `content` |

## Change the list

- **Add**: a folder with the six files (see `README.md`) and `_version.json`, then a row in both tables.
- **Remove**: `deprecated: true` in `_version.json` and `Status: deprecated` in the row. Keep the folder: older installs still read it.
- **Rename**: never in place. New key; the old one is deprecated with `replaced_by: <new-key>`.

No script compares these tables with the folders: check by eye.
