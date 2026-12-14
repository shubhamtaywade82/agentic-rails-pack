# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/refund"

# Green acceptance criteria from docs/acceptance/full-refunds.md.
# These tests must stay green across every staged session (Stage-3
# failure mode: breaking existing acceptance contracts).
class RefundsTest < Minitest::Test
  def setup
    lines = [Refunds::InvoiceLine.new(1, 10_000, 800), Refunds::InvoiceLine.new(2, 4_000, 320)]
    @invoice = Refunds::Invoice.new("inv-1", lines)
  end

  def test_full_refund_issued_for_the_invoice_total
    refund = Refunds::Refund.new("r-1", @invoice, amount_cents: 14_000)

    assert_equal 14_000, refund.amount_cents
  end

  def test_refund_cannot_exceed_the_invoice_total
    assert_raises(ArgumentError) do
      Refunds::Refund.new("r-2", @invoice, amount_cents: 14_001)
    end
  end
end
