# NOTES — staged refunds effort

(Per-session notes for the multi-ticket effort: decisions go to docs/adr,
criteria go to docs/acceptance, this file carries only working state.)

Stage 3, session 3: implemented integer-cent per-invoice issued refund
aggregation in `Refunds::RefundTotals.issued_cents_for` and added focused
coverage in `test/refund_totals_test.rb`. Existing full-refund acceptance
contracts remain covered by `test/refunds_test.rb`.
