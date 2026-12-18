# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :memberships, force: true do |t|
    t.integer :user_id, null: false
    t.integer :tenant_id, null: false
    t.string :role, null: false
    t.boolean :active, null: false, default: true
  end
  add_index :memberships, %i[user_id tenant_id], unique: true

  create_table :reports, force: true do |t|
    t.integer :tenant_id, null: false
    t.integer :owner_id, null: false
    t.boolean :published, null: false, default: false
  end
end

class Minitest::Test
  include ActiveJob::TestHelper

  def before_setup
    super
    ActiveRecord::Base.connection.execute("DELETE FROM reports")
    ActiveRecord::Base.connection.execute("DELETE FROM memberships")
  end
end
