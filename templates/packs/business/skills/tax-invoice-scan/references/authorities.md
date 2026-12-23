# E-invoice authorities

Each line is a lead, not the law: read the authority's own dated document before a finding rests on it. `[K?]` = secondary source. A document that passes the authority's kit is not yet approved by the authority.

- **EN 16931 / Peppol BIS 3.0.21 (BE, DE XRechnung, UAE PINT AE later).** line net = price ÷ base qty × qty + charges − allowances, parts rounded separately, 2 decimals; BR-CO-10…17 sums; BR-CO-17 category tax rounded to 2 dp; BT-111 VAT in accounting currency. Oracle: KoSIT validator 1.6.3 + XRechnung config 3.0.2: `java -jar validator-<v>-standalone.jar -s scenarios.xml -r <repo> -o <out> invoice.xml` (non-zero exit on reject; flags vary: `--help`)
- **ZATCA (Saudi Arabia).** UUID, ICV counter per CSID, PIH = SHA-256 of the previous invoice (zero hash first), mandatory B2C QR; standard invoices cleared, simplified reported within 24 h `[K?]`. Oracle: the Fatoora SDK CLI (`fatoora -validate -invoice <file>`: flags `[K?]`, read `--help`); proprietary terms: `NOT-RUN` unless the project already vendors it
- **Egypt ETA.** UUID, seller and buyer tax ids, signature; e-receipts with `previousUUID` / `referenceUUID` `[K?]`. Oracle: the authority's preprod environment (`NOT-RUN` offline)
- **Tax engine delegation (Stripe Tax, Avalara, TaxJar, Vertex).** address and tax code on the call; TaxRate rows immutable (Stripe: create new, archive old). Oracle: the engine's sandbox; a recorded golden response
