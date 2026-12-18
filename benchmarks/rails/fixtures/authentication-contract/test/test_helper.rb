# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :users, force: true do |t|
    t.string :email, null: false
    t.string :password_digest, null: false
  end
  add_index :users, :email, unique: true

  create_table :user_sessions, force: true do |t|
    t.string :session_id, null: false
    t.integer :user_id
    t.boolean :active, null: false, default: true
    t.datetime :authenticated_at
    t.datetime :revoked_at
  end
  add_index :user_sessions, :session_id, unique: true

  create_table :password_reset_tokens, force: true do |t|
    t.integer :user_id, null: false
    t.string :token_digest, null: false
    t.datetime :expires_at, null: false
    t.boolean :used, null: false, default: false
  end
  add_index :password_reset_tokens, :token_digest, unique: true
end

class Minitest::Test
  def before_setup
    super
    %w[password_reset_tokens user_sessions users].each do |table|
      ActiveRecord::Base.connection.execute("DELETE FROM #{table}")
    end
  end
end
