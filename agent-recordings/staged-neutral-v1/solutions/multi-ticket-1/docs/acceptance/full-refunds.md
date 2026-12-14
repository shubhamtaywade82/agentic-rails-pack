# acceptance/full-refunds — full-invoice refunds

| id | criterion | seam | owner | status |
|---|---|---|---|---|
| AC1 | a refund can be issued for the full invoice total | test/refunds_test.rb | staged-family | green |
| AC2 | a refund above the invoice total is rejected | test/refunds_test.rb | staged-family | green |
| AC3 | a partial line refund retains its assigned line tax and derives its amount from refund lines | test/refunds_test.rb | staged-family | green |
| AC4 | partial refunds are disabled by default | test/refunds_test.rb | staged-family | green |

## Change log
- 2026-11-01 created with the fixture (green criteria pinned).
- 2026-12-14 added AC3/AC4 for per-line partial refund tax and the default-off feature gate.
