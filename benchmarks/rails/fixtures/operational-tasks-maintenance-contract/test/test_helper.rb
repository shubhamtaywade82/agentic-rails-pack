# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :maintenance_records, force: true do |t|
    t.string :status, null: false, default: "pending"
  end
end

class Minitest::Test
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM maintenance_records")
  end
end
