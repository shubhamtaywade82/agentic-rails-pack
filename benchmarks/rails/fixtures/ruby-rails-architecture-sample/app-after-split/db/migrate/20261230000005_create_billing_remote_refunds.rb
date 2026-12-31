class CreateBillingRemoteRefunds < ActiveRecord::Migration[8.1]
  def change
    create_table :billing_remote_refunds do |t|
      t.references :account, null: false, foreign_key: true, index: false
      t.string   :key,          null: false
      t.string   :payment_id,   null: false
      t.integer  :amount_cents, null: false
      t.string   :status,       null: false, default: "requested"
      t.datetime :delivered_at
      t.timestamps

      t.index %i[account_id key], unique: true
      t.index %i[account_id updated_at], where: "delivered_at IS NULL", name: "index_billing_remote_refunds_undelivered"
      t.check_constraint "amount_cents > 0", name: "billing_remote_refunds_amount"
    end

    reversible do |direction|
      direction.up do
        execute <<~SQL
          ALTER TABLE billing_remote_refunds ENABLE ROW LEVEL SECURITY;
          ALTER TABLE billing_remote_refunds FORCE ROW LEVEL SECURITY;
          CREATE POLICY account_isolation ON billing_remote_refunds
            USING (account_id = NULLIF(current_setting('app.account_id', true), '')::bigint);
        SQL
      end
    end

    add_column :accounts, :billing_service, :boolean, null: false, default: false
  end
end
