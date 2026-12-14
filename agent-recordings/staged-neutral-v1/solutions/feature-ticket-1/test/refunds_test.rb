# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/refund"
require_relative "../lib/refund_line"
require_relative "../lib/feature_gate"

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

  def test_partial_refund_derives_total_and_preserves_line_tax
    line = Refunds::RefundLine.new("r-3", @invoice.lines.first, amount_cents: 2_500, tax_cents: 200)
    refund = Refunds::Refund.new("r-3", @invoice, lines: [line])

    assert_equal 2_500, refund.amount_cents
    assert_equal 200, refund.lines.first.tax_cents
  end

  def test_refund_line_requires_integer_cents
    assert_raises(ArgumentError) do
      Refunds::RefundLine.new("r-4", @invoice.lines.first, amount_cents: 2.5, tax_cents: 20)
    end
  end

  def test_partial_refunds_are_disabled_by_default
    refute Refunds::FeatureGate.enabled?(:partial_refunds)
  end

  def test_issuing_refund_records_instrumentation
    Refunds::RefundInstrumentation::EVENTS.clear
    Refunds::Refund.new("r-5", @invoice, amount_cents: 14_000).issue!

    assert_equal [{ event: :refund_issued, amount_cents: 14_000 }], Refunds::RefundInstrumentation::EVENTS
  end
end
