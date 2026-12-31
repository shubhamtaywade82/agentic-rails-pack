class CreateAccountsRoomsBookings < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string  :name,                null: false
      t.string  :api_token_digest,    null: false, index: { unique: true }
      t.integer :refund_window_hours, null: false, default: 24
      t.integer :late_refund_percent, null: false, default: 0
      t.boolean :automatic_refunds,   null: false, default: false
      t.timestamps

      t.check_constraint "refund_window_hours >= 0", name: "accounts_refund_window"
      t.check_constraint "late_refund_percent BETWEEN 0 AND 100", name: "accounts_late_percent"
    end

    create_table :rooms do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.timestamps

      t.index %i[account_id id], unique: true   # the target of the composite foreign key
      t.index %i[account_id name], unique: true # names are unique within an account
    end

    create_table :bookings do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.bigint   :room_id,     null: false
      t.datetime :starts_at,   null: false
      t.integer  :price_cents, null: false
      t.string   :currency,    null: false, default: "EUR"
      t.string   :status,      null: false, default: "confirmed"
      t.string   :payment_id,  null: false
      t.datetime :cancelled_at
      t.timestamps

      t.index %i[account_id id], unique: true
      t.index %i[account_id room_id]
      t.check_constraint "status IN ('confirmed', 'cancelled')", name: "bookings_status"
      t.check_constraint "price_cents >= 0", name: "bookings_price"
      t.check_constraint "(status = 'cancelled') = (cancelled_at IS NOT NULL)",
                         name: "bookings_cancelled_at"
    end

    # A booking cannot point at another account's room, even by mistake.
    add_foreign_key :bookings, :rooms, column: %i[account_id room_id], primary_key: %i[account_id id]
  end
end
