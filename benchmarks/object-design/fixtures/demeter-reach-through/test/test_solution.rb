require "minitest/autorun"
require_relative "../lib/solution"

class TaxTest < Minitest::Test
  def order(country)
    Order.new(customer: Customer.new(address: Address.new(country_code: country)), subtotal_cents: 10_000)
  end

  def test_invoice_tax
    assert_equal 2_000, Invoice.new(order("GB")).tax_cents
  end

  def test_shipment_duty
    assert_equal 500, Shipment.new(order("IN")).duty_cents
  end

  def test_quote_total
    assert_equal 11_800, Quote.new(order("IN")).total_cents
  end
end
