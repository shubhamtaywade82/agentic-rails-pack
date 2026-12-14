# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/refund"
require_relative "../lib/refund_totals"

class RefundTotalsTest < Minitest::Test
  def test_totals_aggregate_issued_refunds_for_one_invoice
    invoice = Refunds::Invoice.new("inv-9", [Refunds::InvoiceLine.new(1, 5_000, 400)])
    other = Refunds::Invoice.new("inv-10", [Refunds::InvoiceLine.new(1, 5_000, 400)])
    refunds = [
      Refunds::Refund.new("r-1", invoice, amount_cents: 2_000),
      Refunds::Refund.new("r-2", invoice, amount_cents: 1_500),
      Refunds::Refund.new("r-3", other, amount_cents: 4_000)
    ]

    assert_equal 3_500, Refunds::RefundTotals.issued_cents_for(refunds, "inv-9")
  end
end
