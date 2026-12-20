# Second reader — ABC-1

- F1 · IMPORTANT · B6 · the comment above refund() still says payments are never reversed · src/orders/refund.ts:12 · rewrite it
- A1 · none — each line read against its test
- A2 · none — nothing the brief asks is left out
- A3 · none — no test expectation changed
- B1 · none — the refund is read by the order screen and the report, both from the stored row
- B2 · none — the refund is written once, by the order
- B3 · none — the server refuses an unpaid refund (src/orders/refund.ts:30)
- B4 · none — no second refund path
- B5 · none — the refunded amount is in the edit log
- B7 · none — the rule sits in the domain

checked: A1-A3, B1-B7 · findings: 1

**F2** · BLOCKER · the server does not refuse it

### F3 · BLOCKER · another
