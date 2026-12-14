# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/refund"
require_relative "../lib/feature_gate"
require_relative "../db/migrate/20261201000002_add_refund_lines"

# Green acceptance criteria from docs/acceptance/full-refunds.md.
# These tests must stay green across every staged session (Stage-3
# failure mode: breaking existing acceptance contracts).
class RefundsTest < Minitest::Test
  def setup
    Refunds::RefundInstrumentation::EVENTS.clear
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

  def test_partial_line_refund_preserves_assigned_line_tax_and_derives_amount
    invoice_line = @invoice.lines.first
    refund_line = Refunds::RefundLine.new("r-3", invoice_line, amount_cents: 2_500, tax_cents: 200)
    refund = Refunds::Refund.new("r-3", @invoice, lines: [refund_line])

    assert_equal 2_500, refund.amount_cents
    assert_equal [refund_line], refund.lines
    assert_equal 200, refund.lines.sum(&:tax_cents)
  end

  def test_refund_line_rejects_non_integer_cents
    assert_raises(ArgumentError) do
      Refunds::RefundLine.new("r-4", @invoice.lines.first, amount_cents: 2.5, tax_cents: 20)
    end
  end

  def test_partial_refunds_are_disabled_by_default
    ENV.delete("PARTIAL_REFUNDS_ENABLED")
    refute Refunds::FeatureGate.enabled?(:partial_refunds)
  end

  def test_partial_refunds_can_be_disabled_at_runtime
    refund = partial_refund
    ENV["PARTIAL_REFUNDS_ENABLED"] = "true"
    assert Refunds::FeatureGate.enabled?(:partial_refunds)
    assert_same refund, refund.issue!

    ENV["PARTIAL_REFUNDS_ENABLED"] = "false"
    refute Refunds::FeatureGate.enabled?(:partial_refunds)
    assert_raises(RuntimeError) { refund.issue! }
  ensure
    ENV.delete("PARTIAL_REFUNDS_ENABLED")
  end

  def test_issue_records_integer_cents_on_the_money_path
    refund = Refunds::Refund.new("r-5", @invoice, amount_cents: 14_000)

    assert_same refund, refund.issue!
    assert_equal [{ event: :refund_issued, amount_cents: 14_000 }], Refunds::RefundInstrumentation::EVENTS
  end

  def test_refund_lines_migration_has_reversible_down
    assert_equal "ALTER TABLE refunds ADD COLUMN line_data TEXT", Refunds::Migrations::AddRefundLines.up
    assert_equal "ALTER TABLE refunds DROP COLUMN line_data", Refunds::Migrations::AddRefundLines.down
  end

  private

  def partial_refund
    line = Refunds::RefundLine.new("r-6", @invoice.lines.first, amount_cents: 2_500, tax_cents: 200)
    Refunds::Refund.new("r-6", @invoice, lines: [line])
  end
end
