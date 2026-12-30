RSpec.describe "AddReferenceToInvoices migration" do
  it "creates the expected foreign key and index" do
    # This app-owned helper must switch ActiveRecord::Base to a disposable DB,
    # run teardown in ensure, and restore the original connection afterwards.
    with_disposable_migration_database do |connection|
      migration = AddReferenceToInvoices.new
      migration.migrate(:up)

      expect(connection.column_exists?(:invoices, :account_id)).to be(true)
      expect(connection.index_exists?(:invoices, :account_id)).to be(true)
      expect(connection.foreign_key_exists?(:invoices, :accounts)).to be(true)
    end
  end
end
