require "rails_helper"

# Real threads need real commits, so this file cannot use transactional tests.
RSpec.describe Bookings, ".cancel from two requests at once" do
  self.use_transactional_tests = false

  after do
    ApplicationRecord.lease_connection.execute("TRUNCATE accounts CASCADE")
  end

  it "records one refund" do
    account = create_account
    booking = create_booking(account)
    gate = Concurrent::CyclicBarrier.new(2)

    results = Array.new(2) do
      Thread.new do
        Rails.application.executor.wrap do
          gate.wait
          Tenancy.with_account(account.id) { described_class.cancel(booking.id) }
        end
      end
    end.map(&:value)

    expect(results.map(&:status)).to eq(%w[cancelled cancelled])
    expect(as(account) { Billing::Refund.count }).to eq(1)
  end
end
