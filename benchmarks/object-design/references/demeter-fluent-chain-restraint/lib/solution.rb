Item = Struct.new(:price_cents, :active, keyword_init: true) do
  def active? = active
end

class Cart
  def initialize(items) = @items = items

  def total_cents(min_price_cents: 0)
    @items.select(&:active?).map(&:price_cents).select { |price| price >= min_price_cents }.sum
  end
end
