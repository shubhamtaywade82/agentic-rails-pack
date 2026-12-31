module Factories
  def create_account(token: SecureRandom.hex(16), **attributes)
    Tenancy::Account.create!(name: "Acme", api_token_digest: Tenancy.digest(token), **attributes)
  end

  def as(account, &block)
    Tenancy.with_account(account.id) { Tenancy.transaction(&block) }
  end

  def create_room(account, name: SecureRandom.hex(4))
    as(account) { Bookings::Room.create!(account_id: account.id, name:) }
  end

  def create_booking(account, starts_at: 3.days.from_now, price_cents: 5_000, **attributes)
    room = create_room(account)

    as(account) do
      Bookings::Booking.create!(account_id: account.id, room_id: room.id, starts_at:, price_cents:,
                                payment_id: "pay_#{SecureRandom.hex(4)}", **attributes)
    end
  end

  def create_refund(account, status: "requested", **attributes)
    as(account) do
      Billing::Refund.create!(account_id: account.id, key: SecureRandom.hex(4), payment_id: "pay_1",
                              amount_cents: 500, status:, **attributes)
    end
  end
end
