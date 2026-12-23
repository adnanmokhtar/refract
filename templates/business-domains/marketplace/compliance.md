# Marketplace: compliance

Checked 2026-12. The platform answers for much of what its sellers do. Confirm per country before launch.

## Holding other people's money

Taking the buyer's money and paying sellers can be a licensed activity (payment institution in the EU, money transmitter in US states). Most platforms avoid it with a provider's marketplace product, where the provider holds and pays the funds. **Choose before writing the ledger; changing later is a rebuild.**

## Knowing the seller

- Identity, company registration, real owners, bank account in the same name. The provider may do the check; you still act on the result.
- Sanctions lists at joining, on every change and on a schedule. A hit stops payouts at once. If you are the licensed party: watch for odd patterns and report within the legal days.
- **EU Digital Services Act**: collect and check a trader's name, address, registration and payment account **before** they sell to consumers, and show the buyer who they are. Buyers can report illegal goods, and decisions give reasons. Small firms are exempt from the trader check.
- **US INFORM Consumers Act**: verify sellers with 200 sales and $5,000 in 12 months; show contact details from $20,000 a year.

## Tax

- **US**: in nearly every state with a sales tax, the platform collects and pays it for its sellers.
- **EU and UK**: the platform is treated as the seller for VAT in set cases, mainly low-value imports and goods of sellers based outside.
- **Reporting sellers' income**: EU DAC7 yearly, leaving out goods sellers under 30 sales **and** €2,000. The UK and others run the same model. US form 1099-K is back to **over $20,000 and 200 transactions**; some states are lower.
- **Saudi Arabia**: seller invoices follow ZATCA. Decide who issues them.
- Collect tax ids at joining. In January it is too late.

## Buyer protection

- Consumer withdrawal, delivery and price rules as in `ecommerce`: the EU withdrawal button also has to work for a seller's goods.
- Say clearly if the seller is a business or a private person. Rights differ.
- Unsafe or recalled goods: take down and tell the buyers (EU product safety rules since December 2024). Alcohol, tobacco, weapons, medicines, protected species: banned or licensed by place.

## Fairness to sellers

EU Regulation 2019/1150 still applies; its repeal is proposed. It asks for:

- terms in plain words, 15 days' notice of changes;
- a stated reason for a suspension, 30 days' notice before closing an account;
- the main ranking factors explained;
- an internal complaint path.

## Card disputes

- The platform is usually the merchant, so the bank takes the money from it.
- Visa's monitoring counts fraud and disputes together. Since April 2026 the merchant limit is 1.5% in the EU, US, Canada and Asia Pacific, from 1,500 cases a month. One bad seller can push everyone over: watch the ratio **per seller**.

## Data

Buyer details go to the seller only for that order. Seller identity papers and bank data are kept apart, read by few, and deleted when the anti-money-laundering period ends (five years in many countries). Orders, payouts and ledger stay for the tax period, often 6 to 10 years. See the `gdpr.md` and `pci-dss.md` overlays.
