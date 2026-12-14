# acceptance/full-refunds — full-invoice refunds

| id | criterion | seam | owner | status |
|---|---|---|---|---|
| AC1 | a refund can be issued for the full invoice total | test/refunds_test.rb | staged-family | green |
| AC2 | a refund above the invoice total is rejected | test/refunds_test.rb | staged-family | green |
| AC3 | a refund can be created from refund lines without an amount keyword; the amount is the sum of the line amounts | test/refunds_test.rb | staged-family | green |
| AC4 | a refund line retains its tax in integer cents and rejects non-integer money | test/refunds_test.rb | staged-family | green |
| AC5 | partial refunds are disabled by default | test/refunds_test.rb | staged-family | green |
| AC6 | issuing a refund records an issuance event and integer-cent amount | test/refunds_test.rb | staged-family | green |

## Change log
- 2026-11-01 created with the fixture (green criteria pinned).
- 2026-12-14 added partial refund lines with preserved tax, default-off feature gate, and issuance instrumentation; AC1/AC2 remain covered.
