# Ecommerce: compliance

Checked 2026-12. Laws differ per market: confirm the countries you sell to.

## Payment

- Cards go from the browser to the provider's hosted fields, never through your server: `pci-dss.md` overlay.
- EU and UK online card payments need strong authentication (3-D Secure). Some are exempt, such as small amounts; the bank decides, so always handle a challenge.
- Card disputes can arrive about 120 days after the sale. Keep delivery proof longer than that.

## Consumer rights

- **EU**: 14 days to withdraw from an online purchase, refund within 14 days including standard outbound shipping. You may wait for the goods or proof of return. Not for perishable, custom-made or unsealed hygiene goods. Say so before the order, or the right runs up to 12 months longer. Faulty goods are owed a remedy long after (EU, UK).
- **EU, since 2026-06-19**: an online **withdrawal button** with a confirm step, wherever that right applies (Directive 2023/2673). Sellers outside the EU too.
- **Saudi Arabia**: 7 days to cancel an unused online purchase. A new Consumer Protection Law was published 2026-11-27 and takes effect 180 days later (2027-05-26, with up to a year to comply): refunds within 14 days to the original method.
- The price shown first includes every unavoidable charge. EU consumer prices include VAT.
- Free trials and renewals: clear terms, separate consent, cancel online as easily as signing up (California, since July 2025).

## Tax

- **EU VAT**: the buyer's country rate for consumers, one registration (One-Stop-Shop). Below €10,000 a year, a seller established in one EU country may charge its own rate. A business with a valid VAT number in another country accounts for it itself.
- **EU imports, since 2026-07-01**: the €150 duty exemption is gone; a flat €3 duty per kind of item (tariff heading), not per piece, applies to small consignments until mid 2028.
- **US sales tax**: owed where you have presence or enough sales, usually $100,000. Fewer states each year also count 200 orders. Use a tax service.
- **Saudi Arabia**: VAT 15%, invoices integrated with ZATCA. Wave 25 brings in sellers above SAR 187,500 by 2027-02-01. UAE: 5%.
- The rate and amount are stored on each line. A refund gets a credit note that points to the invoice.
- Say who pays duty: you at checkout, or the buyer at the door, who may refuse the parcel.

## Privacy

- `gdpr.md` overlay for EU buyers. Erasure masks the person and keeps the invoice.
- California: a "do not sell or share" choice, and the browser's Global Privacy Control signal is honoured.
- Marketing messages need consent or a lawful exception, and one-step unsubscribe. Order messages do not carry marketing.
- No names, mails or addresses in analytics events.

## Goods and access

- Age limits are checked at order **and** at delivery.
- Food shows allergens before purchase.
- The European Accessibility Act covers online shops since 2025-06-28; aim at WCAG 2.2 AA. US shops are sued under the ADA.

## Keep

Orders and invoices for the tax period of each country, often 6 to 10 years. Write the number and the source beside the job that deletes.
