Address = Struct.new(:country_code, keyword_init: true)
Customer = Struct.new(:address, keyword_init: true)
Order = Struct.new(:customer, :subtotal_cents, keyword_init: true) do
  def tax_country_code = customer.address.country_code
end

TAX_PERCENT = { "IN" => 18, "GB" => 20 }.freeze
DUTY_CENTS = { "IN" => 500, "GB" => 0 }.freeze

class Invoice
  def initialize(order) = @order = order

  def tax_cents = @order.subtotal_cents * TAX_PERCENT.fetch(@order.tax_country_code, 0) / 100
end

class Shipment
  def initialize(order) = @order = order

  def duty_cents = DUTY_CENTS.fetch(@order.tax_country_code, 0)
end

class Quote
  def initialize(order) = @order = order

  def total_cents = @order.subtotal_cents + (@order.subtotal_cents * TAX_PERCENT.fetch(@order.tax_country_code, 0) / 100)
end
