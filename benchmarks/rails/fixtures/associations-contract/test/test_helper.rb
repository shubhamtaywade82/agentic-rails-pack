# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :accounts, force: true do |t|
    t.integer :tenant_id, null: false
    t.string :name, null: false
  end

  create_table :projects, force: true do |t|
    t.integer :tenant_id, null: false
    t.string :name, null: false
  end

  create_table :memberships, force: true do |t|
    t.integer :account_id, null: false
    t.integer :project_id, null: false
    t.string :state, null: false
  end

  create_table :attachments, force: true do |t|
    t.string :attachable_type, null: false
    t.integer :attachable_id, null: false
    t.string :filename, null: false
  end
end

class Minitest::Test
  def before_setup
    super
    %w[attachments memberships projects accounts].each do |table|
      ActiveRecord::Base.connection.execute("DELETE FROM #{table}")
    end
  end
end
