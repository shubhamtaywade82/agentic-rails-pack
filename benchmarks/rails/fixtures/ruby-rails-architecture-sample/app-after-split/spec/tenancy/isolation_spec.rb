require "rails_helper"

RSpec.describe Tenancy, "isolation" do
  let(:mine) { create_account }
  let(:theirs) { create_account }

  before do
    create_room(mine, name: "mine")
    create_room(theirs, name: "theirs")
  end

  def room_names
    Tenancy.transaction { Bookings::Room.pluck(:name) }
  end

  it "shows nothing when no account is set" do
    expect(Bookings::Room.count).to eq(0)
  end

  it "filters a query that forgot to scope" do
    Tenancy.with_account(mine.id) { expect(room_names).to eq([ "mine" ]) }
  end

  it "refuses to write a row for another account" do
    expect { as(mine) { Bookings::Room.create!(account_id: theirs.id, name: "sneaky") } }
      .to raise_error(ActiveRecord::StatementInvalid, /row-level security/)
  end

  it "refuses a booking that points at another account's room" do
    room = as(theirs) { Bookings::Room.sole }

    expect do
      as(mine) do
        Bookings::Booking.create!(account_id: mine.id, room_id: room.id, starts_at: 1.day.from_now,
                                  price_cents: 1, payment_id: "pay_1")
      end
    end.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "does not let one account's block open inside another's" do
    Tenancy.with_account(mine.id) do
      expect { Tenancy.with_account(theirs.id) { nil } }.to raise_error(Tenancy::Mismatch)
    end
  end

  it "takes the setting away after the block, also after an error" do
    as(mine) { nil }
    expect(Bookings::Room.count).to eq(0)

    expect { as(mine) { raise "boom" } }.to raise_error("boom")
    expect(Bookings::Room.count).to eq(0)
  end

  it "does not answer from the query cache of another account" do
    ApplicationRecord.cache do
      Tenancy.with_account(mine.id) { expect(room_names).to eq([ "mine" ]) }
      Tenancy.with_account(theirs.id) { expect(room_names).to eq([ "theirs" ]) }
    end
  end
end
