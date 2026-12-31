require "rails_helper"

RSpec.describe Tenancy::Job do
  let(:account) { create_account }

  before do
    stub_const("CountRoomsJob", Class.new(ApplicationJob) do
      include Tenancy::Job
      cattr_accessor :seen

      def perform(*)
        self.class.seen = Tenancy.transaction { Bookings::Room.count }
      end
    end)
    create_room(account)
  end

  it "runs for the account it was enqueued in" do
    Tenancy.with_account(account.id) { CountRoomsJob.perform_later }

    perform_enqueued_jobs

    expect(CountRoomsJob.seen).to eq(1)
  end

  it "cannot be enqueued without an account" do
    expect { CountRoomsJob.perform_later }.to raise_error(Tenancy::Missing)
  end

  it "cannot take a record, because Rails loads it before the account is set" do
    room = as(account) { Bookings::Room.sole }
    Tenancy.with_account(account.id) { CountRoomsJob.perform_later(room) }

    expect { perform_enqueued_jobs }.to raise_error(ActiveJob::DeserializationError)
  end
end
