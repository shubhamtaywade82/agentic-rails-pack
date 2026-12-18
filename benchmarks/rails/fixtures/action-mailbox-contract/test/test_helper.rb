# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :processed_inbound_messages, force: true do |t|
    t.string :message_id, null: false
    t.integer :tenant_id, null: false
    t.datetime :expires_at
  end
  add_index :processed_inbound_messages, :message_id, unique: true
end

class Minitest::Test
  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM processed_inbound_messages")
  end
end
