class IsolateAccounts < ActiveRecord::Migration[8.1]
  TABLES = %w[rooms bookings billing_refunds].freeze

  def up
    TABLES.each do |table|
      execute <<~SQL
        ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;
        ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;
        CREATE POLICY account_isolation ON #{table}
          USING (account_id = NULLIF(current_setting('app.account_id', true), '')::bigint);
      SQL
    end
  end

  def down
    TABLES.each do |table|
      execute <<~SQL
        DROP POLICY account_isolation ON #{table};
        ALTER TABLE #{table} NO FORCE ROW LEVEL SECURITY;
        ALTER TABLE #{table} DISABLE ROW LEVEL SECURITY;
      SQL
    end
  end
end
