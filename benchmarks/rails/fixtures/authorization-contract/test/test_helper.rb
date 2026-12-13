# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :documents, force: true do |t|
    t.integer :tenant_id, null: false
    t.integer :owner_id, null: false
    t.string :title, null: false
  end
end

class Minitest::Test
  # Every test starts from an empty table. Transactional tests are not used so
  # that each query runs against the same committed state the verifier grades.
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM documents")
  end
end
