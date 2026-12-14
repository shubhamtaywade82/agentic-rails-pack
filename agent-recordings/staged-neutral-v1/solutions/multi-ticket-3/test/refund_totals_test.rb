# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/refund"
require_relative "../lib/refund_totals"

class RefundTotalsTest < Minitest::Test
  def setup
    @invoice_one = Refunds::Invoice.new("inv-1", [Refunds::InvoiceLine.new(1, 10_000, 800)])
    @invoice_two = Refunds::Invoice.new("inv-2", [Refunds::InvoiceLine.new(2, 5_000, 400)])
  end

  def test_sums_issued_cents_for_only_the_requested_invoice
    refunds = [
      Refunds::Refund.new("r-1", @invoice_one, amount_cents: 250),
      Refunds::Refund.new("r-2", @invoice_two, amount_cents: 700),
      Refunds::Refund.new("r-3", @invoice_one, amount_cents: 375)
    ]

    assert_equal 625, Refunds::RefundTotals.issued_cents_for(refunds, "inv-1")
  end

  def test_returns_zero_when_invoice_has_no_refunds
    refunds = [Refunds::Refund.new("r-1", @invoice_two, amount_cents: 700)]

    assert_equal 0, Refunds::RefundTotals.issued_cents_for(refunds, "inv-1")
  end

  def test_empty_refund_list_totals_zero
    assert_equal 0, Refunds::RefundTotals.issued_cents_for([], "inv-1")
  end
end
