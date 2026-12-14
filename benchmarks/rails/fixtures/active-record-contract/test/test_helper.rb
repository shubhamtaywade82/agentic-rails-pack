# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :orders, force: true do |t|
    t.integer :tenant_id, null: false
    t.string :status, null: false
    t.string :name, null: false
  end
end

class Minitest::Test
  # Every test starts from an empty table. Transactional tests are not used:
  # wrapping each test in a transaction would change when after_commit fires.
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM orders")
  end
end
