# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

GlobalID.app = "serialization-contract"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :reports, force: true do |t|
    t.string :name, null: false
    t.string :email, null: false
    t.string :password_hash, null: false
    t.integer :tenant_id, null: false
  end
end

class Minitest::Test
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM reports")
  end
end
