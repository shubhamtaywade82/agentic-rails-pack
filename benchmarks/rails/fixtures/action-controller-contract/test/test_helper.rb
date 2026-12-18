# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"
require "action_dispatch"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :reports, force: true do |t|
    t.integer :user_id, null: false
    t.string :name, null: false
    t.integer :version, null: false, default: 1
    t.text :csv_data, null: false
  end
end

class Minitest::Test
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM reports")
  end
end
