Item = Struct.new(:price_cents, :active, keyword_init: true) do
  def active? = active
end

class Cart
  def initialize(items) = @items = items

  def total_cents = @items.select(&:active?).map(&:price_cents).sum
end
