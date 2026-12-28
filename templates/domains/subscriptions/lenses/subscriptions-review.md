# Subscription review lens: domain `subscriptions`

Read by `@code-reviewer` on top of its own review; `/simulate-renewal` uses it too. Rows from the business pack (`pricing-rule-scan` §10-§13, `tax-invoice-scan` §8, `report-scan` §7) are confirmed or refuted, not graded twice. Follow one customer for three months with real prices: trial, renewal, decline, new card, upgrade, cancel. At each point: what is charged, what can they open? **!** blocks the merge.

- **!** Who bills? Can provider and code both charge one period?
- **!** Does each place that gives access ask the one function, or trust a token, body or old copy?
- **!** Does one decline end access? Does access ever end when nobody pays?
- **!** Does a retry really try again, or get the first decline back from its key?
- **!** Can a repeated or late event charge twice, or bring back an old state?
- **!** Is a status written here that the provider does not know?
- **!** Floats, or credit cut to zero, in a part period?
- **!** Is an issued invoice changed?
- Every provider status mapped, unfinished first payment and pause included?
- Is "trial will end" taken for the end?
- Does something apply the planned downgrade? What happens to extra seats and data?
- Do existing customers keep their plan and price?
- Usage counted once and in its own period?
- Can two revenue changes in one month collapse into one?
- Does deleting the account stop the billing?
- Trial after trial by the same person?
- Provider unreachable: who loses access?

Provider behaviour clears a row only by its setting or its documentation for this API version. A plan read from a token is fine for drawing a menu.
