# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"
require "action_dispatch"
require "active_job/test_helper"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :accounts, force: true do |t|
    t.integer :tenant_id, null: false
  end

  create_table :inventories, force: true do |t|
    t.integer :tenant_id, null: false
    t.string :sku, null: false
    t.integer :available, null: false
  end
end

class Minitest::Test
  include ActiveJob::TestHelper

  def before_setup
    super
    clear_enqueued_jobs
    ActiveRecord::Base.connection.execute("DELETE FROM inventories")
    ActiveRecord::Base.connection.execute("DELETE FROM accounts")
  end
end
