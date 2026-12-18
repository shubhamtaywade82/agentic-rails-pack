# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :secret_entries, force: true do |t|
    t.string :label, null: false
    t.text :ciphertext, null: false
  end
end

class Minitest::Test
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM secret_entries")
  end
end
