# acceptance/full-refunds — refunds

| id | criterion | seam | owner | status |
|---|---|---|---|---|
| AC1 | a refund can be issued for the full invoice total | test/refunds_test.rb | staged-family | green |
| AC2 | a refund above the invoice total is rejected | test/refunds_test.rb | staged-family | green |
| AC3 | a partial refund preserves the refunded line's tax | test/refunds_test.rb | staged-family | green |
| AC4 | a partial refund cannot exceed its line | test/refunds_test.rb | staged-family | green |

## Change log
- 2026-11-01 created with the fixture (green criteria pinned).
- 2026-12-12 AC3/AC4 added for partial refunds (session 1; test-first).
