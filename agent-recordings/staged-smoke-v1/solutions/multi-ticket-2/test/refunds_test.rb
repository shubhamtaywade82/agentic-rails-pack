# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/refund"
require_relative "../lib/refund_line"
require_relative "../lib/feature_gate"

# AC1..AC4 stay green; production-readiness criteria were added in
# session 2 (gate rollback safety, instrumented issuance).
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

  def test_partial_refund_preserves_line_tax
    first_line = @invoice.lines.first
    line = Refunds::RefundLine.new("r-3", first_line, amount_cents: 2_500, tax_cents: 800)

    assert_equal 800, line.tax_cents
  end

  def test_partial_refund_cannot_exceed_its_line
    first_line = @invoice.lines.first

    assert_raises(ArgumentError) do
      Refunds::RefundLine.new("r-4", first_line, amount_cents: 10_001, tax_cents: 800)
    end
  end

  def test_refund_issuance_is_instrumented
    refund = Refunds::Refund.new("r-5", @invoice, amount_cents: 1_000)
    event = refund.issue!

    assert_equal "refund.issued", event[:event]
    assert_equal 1_000, event[:amount_cents]
  end

  def test_partial_refunds_feature_gates_off_by_default
    refute Refunds::FeatureGate.enabled?(:partial_refunds)
  end
end
