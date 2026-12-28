# Tax and e-invoice libraries to search for

- **TypeScript:** Stripe Tax `automatic_tax`, Avalara `createTransaction` (right only with an address and a tax code); xmlbuilder2 or a template building UBL / CII.
- **Python:** drafthorse, factur-x or lxml builders (CII / ZUGFeRD); django-money.
- **Ruby:** the avatax and taxjar-ruby gems; a status column or AASM on `Invoice`.
- **PHP:** horstoeko/zugferd, josemmo/einvoicing. Cashier hands tax to Stripe.
- **Java, Kotlin:** Mustang (ZUGFeRD), ph-ubl; a validator step in the Maven build.
- **Go, .NET:** the XML is usually built by hand: search for the namespace, not a library.
