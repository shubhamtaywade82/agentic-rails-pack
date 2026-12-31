require "rails_helper"

RSpec.describe Bookings::CancellationPolicy do
  subject(:policy) { described_class.new(window_hours: 24, late_percent: 50) }

  let(:starts_at) { Time.utc(2027, 3, 10, 12) }

  def refund(now, price_cents: 999)
    policy.refund_cents(price_cents:, starts_at:, now:)
  end

  it "refunds everything up to and including the last second of the window" do
    expect(refund(starts_at - 24.hours)).to eq(999)
  end

  it "refunds the late share one second later, rounded down to whole cents" do
    expect(refund(starts_at - 24.hours + 1.second)).to eq(499)
  end

  it "can refund nothing" do
    strict = described_class.new(window_hours: 24, late_percent: 0)

    expect(strict.refund_cents(price_cents: 999, starts_at:, now: starts_at - 1.hour)).to eq(0)
  end
end
