# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../config/environment"
require "minitest/autorun"

ActiveRecord::Migration.verbose = false

ActiveRecord::Schema.define do
  create_table :organizations, force: true do |t|
    t.string :name, null: false, default: ""
    t.string :slug, null: false, default: ""
    t.integer :tenant_id
  end

  create_table :users, force: true do |t|
    t.string :email, null: false, default: ""
    t.integer :organization_id
  end

  create_table :projects, force: true do |t|
    t.string :name, null: false, default: ""
    t.integer :tenant_id, null: false
    t.text :description
  end

  create_table :invitations, force: true do |t|
    t.string :delivery, null: false, default: "email"
    t.string :address
  end

  create_table :tenant_tokens, force: true do |t|
    t.integer :tenant_id, null: false
    t.string :token, null: false
  end
  add_index :tenant_tokens, %i[tenant_id token], unique: true
end

class Minitest::Test
  def before_setup
    super
    %w[users organizations projects invitations tenant_tokens].each do |table|
      ActiveRecord::Base.connection.execute("DELETE FROM #{table}")
    end
  end
end
