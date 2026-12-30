class Discount
  def self.apply(total_cents, percentage)
    raise ArgumentError unless total_cents >= 0
    raise ArgumentError unless percentage.between?(0, 100)

    (total_cents * (100 - percentage) / 100.0).round
  end
end
